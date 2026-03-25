CREATE OR REPLACE FUNCTION public.marketplace_create_notification(
  p_notification_id UUID DEFAULT NULL,
  p_user_id UUID DEFAULT NULL,
  p_title TEXT DEFAULT '',
  p_body TEXT DEFAULT '',
  p_type TEXT DEFAULT 'general',
  p_data JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_message public.messages%ROWTYPE;
  v_conversation public.conversations%ROWTYPE;
  v_order public.orders%ROWTYPE;
  v_notification public.notifications%ROWTYPE;
  v_message_id UUID;
  v_conversation_id UUID;
  v_order_id UUID;
  v_store_owner_id UUID;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = '42501';
  END IF;

  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'recipient_required' USING ERRCODE = '23502';
  END IF;

  IF auth.uid() <> p_user_id THEN
    CASE lower(COALESCE(p_type, ''))
      WHEN 'newmessage' THEN
        v_message_id := NULLIF(
          COALESCE(
            p_data->>'message_id',
            p_data->>'messageId',
            ''
          ),
          ''
        )::uuid;
        v_conversation_id := NULLIF(
          COALESCE(
            p_data->>'conversation_id',
            p_data->>'conversationId',
            p_data->>'room_id',
            p_data->>'roomId',
            ''
          ),
          ''
        )::uuid;

        IF v_message_id IS NULL THEN
          RAISE EXCEPTION 'message_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT *
          INTO v_message
        FROM public.messages
        WHERE id = v_message_id;

        IF NOT FOUND OR v_message.sender_id <> auth.uid() THEN
          RAISE EXCEPTION 'message_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT *
          INTO v_conversation
        FROM public.conversations
        WHERE id = COALESCE(v_conversation_id, v_message.conversation_id);

        IF NOT FOUND OR v_message.conversation_id <> v_conversation.id THEN
          RAISE EXCEPTION 'message_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        IF v_conversation.user_id = p_user_id
           OR p_user_id = ANY(v_conversation.participant_ids) THEN
          NULL;
        ELSE
          SELECT CASE
                   WHEN owner_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                     THEN owner_id::uuid
                   ELSE NULL
                 END
            INTO v_store_owner_id
          FROM public.stores
          WHERE id = v_conversation.store_id;

          IF v_store_owner_id IS NULL OR v_store_owner_id <> p_user_id THEN
            RAISE EXCEPTION 'message_notification_forbidden'
              USING ERRCODE = '42501';
          END IF;
        END IF;

      WHEN 'neworder' THEN
        v_order_id := NULLIF(
          COALESCE(
            p_data->>'order_id',
            p_data->>'orderId',
            ''
          ),
          ''
        )::uuid;

        IF v_order_id IS NULL THEN
          RAISE EXCEPTION 'order_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT *
          INTO v_order
        FROM public.orders
        WHERE id = v_order_id;

        IF NOT FOUND OR v_order.user_id <> auth.uid() THEN
          RAISE EXCEPTION 'order_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT CASE
                 WHEN owner_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                   THEN owner_id::uuid
                 ELSE NULL
               END
          INTO v_store_owner_id
        FROM public.stores
        WHERE id = v_order.store_id;

        IF v_store_owner_id IS NULL OR v_store_owner_id <> p_user_id THEN
          RAISE EXCEPTION 'order_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

      WHEN 'orderstatusupdate' THEN
        v_order_id := NULLIF(
          COALESCE(
            p_data->>'order_id',
            p_data->>'orderId',
            ''
          ),
          ''
        )::uuid;

        IF v_order_id IS NULL THEN
          RAISE EXCEPTION 'order_status_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT *
          INTO v_order
        FROM public.orders
        WHERE id = v_order_id;

        IF NOT FOUND OR v_order.user_id <> p_user_id THEN
          RAISE EXCEPTION 'order_status_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT CASE
                 WHEN owner_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                   THEN owner_id::uuid
                 ELSE NULL
               END
          INTO v_store_owner_id
        FROM public.stores
        WHERE id = v_order.store_id;

        IF v_store_owner_id IS NULL OR v_store_owner_id <> auth.uid() THEN
          RAISE EXCEPTION 'order_status_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

      ELSE
        RAISE EXCEPTION 'cross_user_notification_forbidden'
          USING ERRCODE = '42501';
    END CASE;
  END IF;

  INSERT INTO public.notifications (
    id,
    user_id,
    title,
    body,
    type,
    is_read,
    data,
    created_at
  )
  VALUES (
    COALESCE(p_notification_id, gen_random_uuid()),
    p_user_id,
    COALESCE(p_title, ''),
    COALESCE(p_body, ''),
    COALESCE(p_type, 'general'),
    FALSE,
    COALESCE(p_data, '{}'::jsonb),
    timezone('utc', now())
  )
  ON CONFLICT (id)
  DO UPDATE
  SET
    title = EXCLUDED.title,
    body = EXCLUDED.body,
    type = EXCLUDED.type,
    data = EXCLUDED.data
  RETURNING *
    INTO v_notification;

  RETURN to_jsonb(v_notification);
END;
$$;

GRANT EXECUTE ON FUNCTION public.marketplace_create_notification(
  UUID,
  UUID,
  TEXT,
  TEXT,
  TEXT,
  JSONB
) TO authenticated;
