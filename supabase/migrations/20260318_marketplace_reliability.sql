BEGIN;

CREATE TABLE IF NOT EXISTS public.marketplace_idempotency_keys (
  operation        TEXT NOT NULL,
  idempotency_key  TEXT NOT NULL,
  user_id          TEXT NOT NULL,
  response         JSONB,
  status           TEXT NOT NULL DEFAULT 'completed',
  created_at       TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  PRIMARY KEY (operation, idempotency_key)
);

CREATE TABLE IF NOT EXISTS public.order_items (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id      UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  product_id    UUID NOT NULL,
  store_id      UUID REFERENCES public.stores(id) ON DELETE SET NULL,
  product_name  TEXT NOT NULL DEFAULT '',
  unit_price    DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  quantity      INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  subtotal      DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  metadata      JSONB NOT NULL DEFAULT '{}',
  created_at    TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS order_type TEXT NOT NULL DEFAULT 'delivery',
  ADD COLUMN IF NOT EXISTS payment_method TEXT NOT NULL DEFAULT 'cash',
  ADD COLUMN IF NOT EXISTS checkout_key TEXT,
  ADD COLUMN IF NOT EXISTS confirmed_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS failure_reason TEXT;

ALTER TABLE public.conversations
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS store_id UUID REFERENCES public.stores(id) ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now());

ALTER TABLE public.messages
  ADD COLUMN IF NOT EXISTS media_url TEXT,
  ADD COLUMN IF NOT EXISTS media_type TEXT,
  ADD COLUMN IF NOT EXISTS idempotency_key TEXT,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  ADD COLUMN IF NOT EXISTS read_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS edited_at TIMESTAMPTZ;

ALTER TABLE public.favorites
  ALTER COLUMN type SET DEFAULT 'store';

WITH ranked_cart AS (
  SELECT
    id,
    user_id,
    product_id,
    ROW_NUMBER() OVER (
      PARTITION BY user_id, product_id
      ORDER BY created_at NULLS FIRST, id::text
    ) AS rn,
    SUM(quantity) OVER (
      PARTITION BY user_id, product_id
    ) AS merged_quantity,
    FIRST_VALUE(store_id) OVER (
      PARTITION BY user_id, product_id
      ORDER BY updated_at DESC NULLS LAST, created_at DESC NULLS LAST, id::text DESC
    ) AS merged_store_id,
    FIRST_VALUE(price) OVER (
      PARTITION BY user_id, product_id
      ORDER BY updated_at DESC NULLS LAST, created_at DESC NULLS LAST, id::text DESC
    ) AS merged_price
  FROM public.cart_items
)
UPDATE public.cart_items AS cart
SET
  store_id = ranked_cart.merged_store_id,
  quantity = ranked_cart.merged_quantity,
  price = ranked_cart.merged_price
FROM ranked_cart
WHERE cart.id = ranked_cart.id
  AND ranked_cart.rn = 1;

WITH ranked_cart AS (
  SELECT
    id,
    ROW_NUMBER() OVER (
      PARTITION BY user_id, product_id
      ORDER BY created_at NULLS FIRST, id::text
    ) AS rn
  FROM public.cart_items
)
DELETE FROM public.cart_items AS cart
USING ranked_cart
WHERE cart.id = ranked_cart.id
  AND ranked_cart.rn > 1;

WITH ranked_product_favorites AS (
  SELECT
    id,
    ROW_NUMBER() OVER (
      PARTITION BY user_id, product_id, type
      ORDER BY created_at NULLS FIRST, id::text
    ) AS rn
  FROM public.favorites
  WHERE type = 'product'
)
DELETE FROM public.favorites AS favorite
USING ranked_product_favorites
WHERE favorite.id = ranked_product_favorites.id
  AND ranked_product_favorites.rn > 1;

WITH ranked_store_favorites AS (
  SELECT
    id,
    ROW_NUMBER() OVER (
      PARTITION BY user_id, store_id, type
      ORDER BY created_at NULLS FIRST, id::text
    ) AS rn
  FROM public.favorites
  WHERE type = 'store'
)
DELETE FROM public.favorites AS favorite
USING ranked_store_favorites
WHERE favorite.id = ranked_store_favorites.id
  AND ranked_store_favorites.rn > 1;

CREATE UNIQUE INDEX IF NOT EXISTS idx_cart_items_user_product_unique
  ON public.cart_items(user_id, product_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_orders_user_checkout_key
  ON public.orders(user_id, checkout_key)
  WHERE checkout_key IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_order_items_order_product
  ON public.order_items(order_id, product_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_favorites_user_store_type
  ON public.favorites(user_id, store_id, type)
  WHERE type = 'store';

CREATE UNIQUE INDEX IF NOT EXISTS idx_favorites_user_product_type
  ON public.favorites(user_id, product_id, type)
  WHERE type = 'product';

CREATE UNIQUE INDEX IF NOT EXISTS idx_conversations_user_store_unique
  ON public.conversations(user_id, store_id)
  WHERE user_id IS NOT NULL AND store_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_messages_idempotency_unique
  ON public.messages(conversation_id, sender_id, idempotency_key)
  WHERE idempotency_key IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_user_orders_user_order
  ON public.user_orders(user_id, order_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_store_orders_store_order
  ON public.store_orders(store_id, order_id);

CREATE INDEX IF NOT EXISTS idx_orders_store_created_at
  ON public.orders(store_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_orders_user_created_at
  ON public.orders(user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_messages_conversation_created_at
  ON public.messages(conversation_id, created_at DESC);

CREATE OR REPLACE FUNCTION public.set_row_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = timezone('utc', now());
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS set_orders_updated_at ON public.orders;
CREATE TRIGGER set_orders_updated_at
BEFORE UPDATE ON public.orders
FOR EACH ROW
EXECUTE PROCEDURE public.set_row_updated_at();

DROP TRIGGER IF EXISTS set_order_items_updated_at ON public.order_items;
CREATE TRIGGER set_order_items_updated_at
BEFORE UPDATE ON public.order_items
FOR EACH ROW
EXECUTE PROCEDURE public.set_row_updated_at();

DROP TRIGGER IF EXISTS set_cart_items_updated_at ON public.cart_items;
CREATE TRIGGER set_cart_items_updated_at
BEFORE UPDATE ON public.cart_items
FOR EACH ROW
EXECUTE PROCEDURE public.set_row_updated_at();

DROP TRIGGER IF EXISTS set_conversations_updated_at ON public.conversations;
CREATE TRIGGER set_conversations_updated_at
BEFORE UPDATE ON public.conversations
FOR EACH ROW
EXECUTE PROCEDURE public.set_row_updated_at();

DROP TRIGGER IF EXISTS set_messages_updated_at ON public.messages;
CREATE TRIGGER set_messages_updated_at
BEFORE UPDATE ON public.messages
FOR EACH ROW
EXECUTE PROCEDURE public.set_row_updated_at();

DROP TRIGGER IF EXISTS set_marketplace_idempotency_updated_at ON public.marketplace_idempotency_keys;
CREATE TRIGGER set_marketplace_idempotency_updated_at
BEFORE UPDATE ON public.marketplace_idempotency_keys
FOR EACH ROW
EXECUTE PROCEDURE public.set_row_updated_at();

ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "order_items_access" ON public.order_items;
CREATE POLICY "order_items_access" ON public.order_items
FOR SELECT
USING (
  order_id IN (
    SELECT orders.id
    FROM public.orders
    WHERE orders.user_id = auth.uid()::text
       OR orders.store_id IN (
         SELECT stores.id
         FROM public.stores
         WHERE stores.owner_id = auth.uid()::text
       )
  )
);

CREATE OR REPLACE FUNCTION public.marketplace_add_to_cart(
  p_user_id UUID,
  p_product_id UUID,
  p_quantity INTEGER,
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
  v_cart_row public.cart_items%ROWTYPE;
  v_existing_store_id UUID;
  v_available_stock INTEGER;
  v_response JSONB;
  v_warning JSONB := '[]'::jsonb;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> p_user_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not allowed to modify this cart.',
        'action', 'Sign in again before retrying.'
      )
    );
  END IF;

  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_quantity',
        'message', 'The requested quantity must be at least 1.',
        'action', 'Choose a quantity greater than zero and try again.'
      )
    );
  END IF;

  IF p_idempotency_key IS NOT NULL THEN
    SELECT response
      INTO v_response
    FROM public.marketplace_idempotency_keys
    WHERE operation = 'add_to_cart'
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
        'action', 'Remove it from your cart and choose another item.'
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
        'action', 'Try another store or come back later.'
      )
    );
  END IF;

  SELECT cart_items.store_id
    INTO v_existing_store_id
  FROM public.cart_items
  WHERE cart_items.user_id = p_user_id
  LIMIT 1;

  IF v_existing_store_id IS NOT NULL AND v_existing_store_id <> v_product.store_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'mixed_store_cart',
        'message', 'Items from different stores cannot share one cart.',
        'action', 'Clear the current cart or split the order by store.'
      )
    );
  END IF;

  v_available_stock := GREATEST(
    COALESCE(v_product.stock_count, 0),
    COALESCE(v_product.quantity, 0)
  );

  IF v_product.is_available = FALSE OR v_available_stock <= 0 THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'out_of_stock',
        'message', 'This product is currently out of stock.',
        'action', 'Choose a different item or try again later.'
      )
    );
  END IF;

  INSERT INTO public.cart_items (
    user_id,
    store_id,
    product_id,
    quantity,
    price
  )
  VALUES (
    p_user_id,
    v_product.store_id,
    p_product_id,
    LEAST(p_quantity, v_available_stock),
    v_product.price
  )
  ON CONFLICT (user_id, product_id)
  DO UPDATE
  SET
    store_id = EXCLUDED.store_id,
    price = EXCLUDED.price,
    quantity = LEAST(public.cart_items.quantity + EXCLUDED.quantity, v_available_stock)
  RETURNING *
    INTO v_cart_row;

  IF v_cart_row.quantity >= v_available_stock THEN
    v_warning := jsonb_build_array('Quantity was capped at the available stock.');
  END IF;

  v_response := jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', v_warning,
    'error', NULL,
    'data', jsonb_build_object(
      'id', v_cart_row.id,
      'user_id', v_cart_row.user_id,
      'store_id', v_cart_row.store_id,
      'product_id', v_cart_row.product_id,
      'quantity', v_cart_row.quantity,
      'price', v_cart_row.price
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
      'add_to_cart',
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
END;
$$;

CREATE OR REPLACE FUNCTION public.marketplace_get_or_create_chat(
  p_user_id UUID,
  p_store_id UUID,
  p_idempotency_key TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_store public.stores%ROWTYPE;
  v_conversation public.conversations%ROWTYPE;
  v_owner_uuid UUID;
  v_participants UUID[];
  v_response JSONB;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> p_user_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not allowed to open this conversation.',
        'action', 'Sign in again before retrying.'
      )
    );
  END IF;

  IF p_idempotency_key IS NOT NULL THEN
    SELECT response
      INTO v_response
    FROM public.marketplace_idempotency_keys
    WHERE operation = 'get_or_create_chat'
      AND idempotency_key = p_idempotency_key;

    IF v_response IS NOT NULL THEN
      RETURN v_response;
    END IF;
  END IF;

  SELECT *
    INTO v_store
  FROM public.stores
  WHERE id = p_store_id
  FOR UPDATE;

  IF NOT FOUND OR v_store.is_active = FALSE THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_unavailable',
        'message', 'This store is not available for chat right now.',
        'action', 'Try again later.'
      )
    );
  END IF;

  v_participants := ARRAY[p_user_id];

  IF v_store.owner_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
    v_owner_uuid := v_store.owner_id::uuid;
    v_participants := ARRAY[p_user_id, v_owner_uuid];
  END IF;

  INSERT INTO public.conversations (
    user_id,
    store_id,
    participant_ids,
    is_active
  )
  VALUES (
    p_user_id,
    p_store_id,
    v_participants,
    TRUE
  )
  ON CONFLICT (user_id, store_id)
  DO UPDATE
  SET
    participant_ids = EXCLUDED.participant_ids,
    is_active = TRUE,
    updated_at = timezone('utc', now())
  RETURNING *
    INTO v_conversation;

  v_response := jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', '[]'::jsonb,
    'error', NULL,
    'data', row_to_json(v_conversation)
  );

  IF p_idempotency_key IS NOT NULL THEN
    INSERT INTO public.marketplace_idempotency_keys (
      operation,
      idempotency_key,
      user_id,
      response
    )
    VALUES (
      'get_or_create_chat',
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
END;
$$;

CREATE OR REPLACE FUNCTION public.marketplace_send_message(
  p_conversation_id UUID,
  p_sender_id UUID,
  p_content TEXT,
  p_media_url TEXT DEFAULT NULL,
  p_media_type TEXT DEFAULT NULL,
  p_idempotency_key TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_conversation public.conversations%ROWTYPE;
  v_message public.messages%ROWTYPE;
  v_response JSONB;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> p_sender_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not allowed to send messages in this conversation.',
        'action', 'Sign in again before retrying.'
      )
    );
  END IF;

  IF COALESCE(trim(p_content), '') = '' AND COALESCE(trim(p_media_url), '') = '' THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'empty_message',
        'message', 'Cannot send an empty message.',
        'action', 'Write a message or attach media before sending.'
      )
    );
  END IF;

  IF p_idempotency_key IS NOT NULL THEN
    SELECT response
      INTO v_response
    FROM public.marketplace_idempotency_keys
    WHERE operation = 'send_message'
      AND idempotency_key = p_idempotency_key;

    IF v_response IS NOT NULL THEN
      RETURN v_response;
    END IF;
  END IF;

  SELECT *
    INTO v_conversation
  FROM public.conversations
  WHERE id = p_conversation_id
  FOR UPDATE;

  IF NOT FOUND OR v_conversation.is_active = FALSE THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'conversation_missing',
        'message', 'This chat thread is no longer available.',
        'action', 'Reopen the chat and try again.'
      )
    );
  END IF;

  IF v_conversation.user_id <> p_sender_id
     AND NOT (p_sender_id = ANY(v_conversation.participant_ids)) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'chat_mapping_invalid',
        'message', 'This message does not belong to the selected chat thread.',
        'action', 'Refresh the conversation and try again.'
      )
    );
  END IF;

  INSERT INTO public.messages (
    conversation_id,
    sender_id,
    content,
    media_url,
    media_type,
    idempotency_key
  )
  VALUES (
    p_conversation_id,
    p_sender_id,
    COALESCE(trim(p_content), ''),
    p_media_url,
    p_media_type,
    p_idempotency_key
  )
  ON CONFLICT (conversation_id, sender_id, idempotency_key)
  DO UPDATE
  SET
    content = EXCLUDED.content,
    media_url = EXCLUDED.media_url,
    media_type = EXCLUDED.media_type
  RETURNING *
    INTO v_message;

  UPDATE public.conversations
  SET
    last_message = COALESCE(NULLIF(trim(p_content), ''), '[media]'),
    last_message_at = timezone('utc', now()),
    is_active = TRUE
  WHERE id = p_conversation_id
  RETURNING *
    INTO v_conversation;

  v_response := jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', '[]'::jsonb,
    'error', NULL,
    'data', row_to_json(v_message)
  );

  IF p_idempotency_key IS NOT NULL THEN
    INSERT INTO public.marketplace_idempotency_keys (
      operation,
      idempotency_key,
      user_id,
      response
    )
    VALUES (
      'send_message',
      p_idempotency_key,
      p_sender_id::text,
      v_response
    )
    ON CONFLICT (operation, idempotency_key)
    DO UPDATE SET
      response = EXCLUDED.response,
      updated_at = timezone('utc', now());
  END IF;

  RETURN v_response;
END;
$$;

CREATE OR REPLACE FUNCTION public.marketplace_checkout(
  p_user_id UUID,
  p_order_type TEXT,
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
    v_total,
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
      'total_price', v_order.total_price,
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

GRANT EXECUTE ON FUNCTION public.marketplace_add_to_cart(UUID, UUID, INTEGER, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.marketplace_get_or_create_chat(UUID, UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.marketplace_send_message(UUID, UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.marketplace_checkout(UUID, TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.order_items;
    EXCEPTION
      WHEN duplicate_object THEN NULL;
    END;
  END IF;
END $$;

COMMIT;
