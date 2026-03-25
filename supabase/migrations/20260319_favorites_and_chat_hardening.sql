BEGIN;

ALTER TABLE public.favorites
  DROP CONSTRAINT IF EXISTS favorites_user_id_store_id_product_id_type_key;

CREATE UNIQUE INDEX IF NOT EXISTS idx_favorites_user_store_type
  ON public.favorites(user_id, store_id, type)
  WHERE type = 'store';

CREATE UNIQUE INDEX IF NOT EXISTS idx_favorites_user_product_type
  ON public.favorites(user_id, product_id, type)
  WHERE type = 'product';

CREATE UNIQUE INDEX IF NOT EXISTS idx_conversations_user_store_unique
  ON public.conversations(user_id, store_id)
  WHERE user_id IS NOT NULL AND store_id IS NOT NULL;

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

  SELECT *
    INTO v_conversation
  FROM public.conversations
  WHERE user_id = p_user_id
    AND store_id = p_store_id
  ORDER BY updated_at DESC NULLS LAST, created_at DESC NULLS LAST
  LIMIT 1;

  IF FOUND THEN
    v_response := jsonb_build_object(
      'success', true,
      'status', 'success',
      'warnings', '[]'::jsonb,
      'error', NULL,
      'data', row_to_json(v_conversation)
    );
  ELSE
    v_participants := ARRAY[p_user_id];

    IF v_store.owner_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
      v_owner_uuid := v_store.owner_id::uuid;
      v_participants := ARRAY[p_user_id, v_owner_uuid];
    END IF;

    BEGIN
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
    EXCEPTION
      WHEN unique_violation THEN
        SELECT *
          INTO v_conversation
        FROM public.conversations
        WHERE user_id = p_user_id
          AND store_id = p_store_id
        ORDER BY updated_at DESC NULLS LAST, created_at DESC NULLS LAST
        LIMIT 1;
    END;

    v_response := jsonb_build_object(
      'success', true,
      'status', 'success',
      'warnings', '[]'::jsonb,
      'error', NULL,
      'data', row_to_json(v_conversation)
    );
  END IF;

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

GRANT EXECUTE ON FUNCTION public.marketplace_get_or_create_chat(UUID, UUID, TEXT) TO authenticated;

COMMIT;
