-- ============================================================
-- FIX marketplace_create_notification: TEXT orders.user_id vs UUID
-- ============================================================
-- `orders.user_id` is TEXT (20260316_fix_owner_id_type.sql). The function
-- (20260321_add_notification_rpc.sql) compared it with UUID values:
--
--   :118  v_order.user_id <> auth.uid()      -- 'neworder'
--   :157  v_order.user_id <> p_user_id       -- 'orderstatusupdate'
--
-- PL/pgSQL does not type-check those at CREATE; at run time there is no
-- `text <> uuid` operator, so both branches raised 42883 on every call.
-- The callers swallow it (ui/checkout/checkout.dart:425-436,
-- ui/store/components/order_fulfilment.dart:282-296), so a store never got
-- its new-order notification row and a shopper never got a status row.
-- notification_repository.dart:489-494 also reads 42883 as "RPC missing",
-- but its direct-insert fallback applies only to your own notification, so
-- cross-user rows were never written at all.
--
-- ── Changes, signature identical ────────────────────────────────────────────
--
--   1. Both comparisons cast the UUID side to text and use IS DISTINCT FROM.
--      With plain `<>`, an order whose user_id is NULL made the condition
--      NULL, IF treated it as false, and the check PASSED; IS DISTINCT FROM
--      refuses it.
--   2. A notification id that already belongs to a DIFFERENT recipient is
--      refused with 42501 ('notification_recipient_mismatch') before the
--      upsert. Before, a caller could pass p_user_id = themself (no cross-user
--      check applies) together with the id of SOMEONE ELSE's notification,
--      and ON CONFLICT (id) DO UPDATE overwrote its title, body and data.
--      Ids are client-generated (notification_repository.dart:496-505). A
--      replay of the same id for the same recipient still updates as before.
--      It raises rather than writing nothing, like every other refusal in this
--      function, so the caller never reads a skipped write as success.
--
-- Everything else is restated verbatim. CREATE OR REPLACE with the same six
-- parameter names, types and defaults keeps the existing grant and creates
-- no overload (no PGRST203). The GRANT is repeated for a fresh database.
-- ============================================================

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

        -- FIX (20260914): orders.user_id is TEXT; compare as text.
        IF NOT FOUND OR v_order.user_id IS DISTINCT FROM auth.uid()::text THEN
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

        -- FIX (20260914): orders.user_id is TEXT; compare as text.
        IF NOT FOUND OR v_order.user_id IS DISTINCT FROM p_user_id::text THEN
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

  -- FIX (20260914): never overwrite another recipient's notification.
  IF p_notification_id IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.notifications n
    WHERE n.id = p_notification_id
      AND n.user_id <> p_user_id
  ) THEN
    RAISE EXCEPTION 'notification_recipient_mismatch'
      USING ERRCODE = '42501';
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

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.marketplace_create_notification(UUID, UUID, TEXT, TEXT, TEXT, JSONB) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on marketplace_create_notification; verify manually.';
END $$;

GRANT EXECUTE ON FUNCTION public.marketplace_create_notification(
  UUID,
  UUID,
  TEXT,
  TEXT,
  TEXT,
  JSONB
) TO authenticated;

NOTIFY pgrst, 'reload schema';
