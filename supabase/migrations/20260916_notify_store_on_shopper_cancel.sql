-- ============================================================
-- NOTIFICATIONS: a shopper who cancels their order notifies the store
-- (feature 4, shopper-side cancel)
-- ============================================================
-- APPLY AFTER 20260914_fix_notification_rpc_types.sql (migration 3 in
-- docs/engineering/STATUS.md §1.2). This file restates that definition, so
-- applying 3 afterwards would silently remove the new arm; the opening guard
-- refuses to run until 3 is live. Nothing else is required: the cancel itself
-- goes through `marketplace_set_order_status` (20260912_order_status_ladder.sql,
-- applied), which lets the shopper cancel up to preparing.
--
-- No later migration touches this function: only 20260321_add_notification_rpc.sql
-- and 20260914_fix_notification_rpc_types.sql define it, and neither
-- 20260915_pos_submit_order.sql nor the other 20260916_* files reference it or
-- `notifications`.
--
-- ── The one change ──────────────────────────────────────────────────────────
--
-- A new CASE arm, `WHEN 'ordercancelled'`, before ELSE. Proposed by commerce
-- (docs/engineering/reports/commerce.md, 2026-09-15, Needs from other teams ->
-- backend) and checked against the 0914 body: it uses only the declared
-- variables v_order_id, v_order and v_store_owner_id, and the store-owner
-- lookup is the same uuid-shaped CASE the other arms use. It admits a
-- cross-user call only when ALL hold:
--   * p_data->>'order_id' (or 'orderId') is an order id
--   * that order's user_id = auth.uid()::text (the caller is its shopper)
--   * lower(status) = 'cancelled' (the cancel has already been written)
--   * p_user_id = that order's store owner_id, which must be uuid-shaped
-- Otherwise: RAISE 'order_cancel_notification_forbidden', ERRCODE 42501.
-- The arm runs only for a cross-user call (auth.uid() <> p_user_id), like the
-- others. p_type is lowercased, so the client's 'orderCancelled' matches.
--
-- Everything else is 20260914_fix_notification_rpc_types.sql verbatim: same six
-- parameter names, types and defaults, so CREATE OR REPLACE keeps the grant
-- and creates no overload (no PGRST203). SECURITY DEFINER and
-- `SET search_path = public` are unchanged.
--
-- Before this file is applied, the same call falls to ELSE and raises
-- 'cross_user_notification_forbidden', ERRCODE 42501.
--
-- Idempotent: CREATE OR REPLACE; the guard only reads.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ────────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_count INTEGER;
  v_src TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('orders', 'id'), ('orders', 'user_id'), ('orders', 'store_id'),
      ('orders', 'status'),
      ('stores', 'id'), ('stores', 'owner_id'),
      ('notifications', 'id'), ('notifications', 'user_id'),
      ('notifications', 'title'), ('notifications', 'body'),
      ('notifications', 'type'), ('notifications', 'is_read'),
      ('notifications', 'data'), ('notifications', 'created_at')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'notify_store_on_shopper_cancel aborted: missing column(s): %. Nothing was changed.', v_missing;
  END IF;

  SELECT count(*)
    INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'marketplace_create_notification';

  IF v_count <> 1 THEN
    RAISE EXCEPTION 'notify_store_on_shopper_cancel aborted: expected exactly one public.marketplace_create_notification, found %. Nothing was changed.', v_count;
  END IF;

  SELECT p.prosrc
    INTO v_src
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'marketplace_create_notification'
    AND p.oid = to_regprocedure('public.marketplace_create_notification(uuid, uuid, text, text, text, jsonb)');

  IF v_src IS NULL THEN
    RAISE EXCEPTION 'notify_store_on_shopper_cancel aborted: marketplace_create_notification does not have the six-parameter signature (uuid, uuid, text, text, text, jsonb). Nothing was changed.';
  END IF;

  IF position('notification_recipient_mismatch' IN v_src) = 0 THEN
    RAISE EXCEPTION 'notify_store_on_shopper_cancel aborted: 20260914_fix_notification_rpc_types.sql is not applied (its recipient check is absent). Apply it first; this file restates it. Nothing was changed.';
  END IF;
END $$;

-- ── 2. The function ─────────────────────────────────────────────────────────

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

      -- NEW (20260916): the shopper tells the store they cancelled.
      WHEN 'ordercancelled' THEN
        v_order_id := NULLIF(
          COALESCE(
            p_data->>'order_id',
            p_data->>'orderId',
            ''
          ),
          ''
        )::uuid;

        IF v_order_id IS NULL THEN
          RAISE EXCEPTION 'order_cancel_notification_forbidden'
            USING ERRCODE = '42501';
        END IF;

        SELECT *
          INTO v_order
        FROM public.orders
        WHERE id = v_order_id;

        -- Only the order's own shopper, and only once it really is cancelled.
        IF NOT FOUND
           OR v_order.user_id IS DISTINCT FROM auth.uid()::text
           OR lower(COALESCE(v_order.status, '')) <> 'cancelled' THEN
          RAISE EXCEPTION 'order_cancel_notification_forbidden'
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
          RAISE EXCEPTION 'order_cancel_notification_forbidden'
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

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. select count(*) from pg_proc where proname = 'marketplace_create_notification';
--    -> 1
-- 2. select position('ordercancelled' in prosrc) > 0 as has_cancel_arm,
--           position('notification_recipient_mismatch' in prosrc) > 0 as has_0914_fix,
--           prosecdef
--    from pg_proc where proname = 'marketplace_create_notification';
--    -> true, true, true
-- 3. select has_function_privilege('authenticated',
--      'public.marketplace_create_notification(uuid,uuid,text,text,text,jsonb)', 'execute');
--    -> true
-- 4. After a signed-in shopper cancels and the app sends the notification:
--    select user_id, type, data->>'order_id', created_at from public.notifications
--    where lower(type) = 'ordercancelled' order by created_at desc limit 5;
