-- ============================================================
-- 20260924_notify_customer_on_order_status.sql
-- ============================================================
-- The customer's order-status notification becomes a fact of the status
-- change itself, written by the database in the same transaction as the
-- change, whoever made it.
--
-- NOT APPLIED. The CTO approves this file on its own.
--
-- ✔ APPLY GATE CLEARED by the messaging batch of 2026-09-24 (lead verified).
--    The gate was: a cancel writes type 'orderCancelled', and
--    `notificationBodyOf` (lib/ui/pages/chat_sections.dart) rendered that type
--    as `notificationOrderCancelledBody` = "The shopper cancelled this order."
--    — store-facing copy a shopper would have read about themselves.
--    messaging now branches it on the recipient
--    (`notificationIsOrderCustomerCopy`, using `data.changed_by` and
--    `data.route_name`), so the shopper reads "Your order was cancelled." with
--    "The store cancelled this order." beneath it, and the store keeps its own
--    line. The `-- APPLY GATE` line below therefore stays as written, and that
--    same batch collapses the trigger's row with the client's on read
--    (`_statusChangeKey`), so the shopper sees one row per change, not two.
--
-- ── What happens today (the gap this closes) ────────────────────────────────
-- The CLIENT writes the customer's notification, in `applyStoreOrderStatus`
-- (lib/ui/store/components/order_fulfilment.dart), by calling
-- `marketplace_create_notification` after the status write. Three holes:
--
--   1. Any other status write notifies nobody: `pos_set_order_status` (the
--      café till, and the Preparing / Ready buttons), `pos_close_tab` and
--      `pos_cancel_tab` (20260922_pos_close_tab.sql), a direct owner UPDATE,
--      the dashboard, or a hand fix in the SQL editor.
--   2. If the store's app fails, loses the network or is closed between the
--      status write and the notification call, the customer is never told.
--      The status write has already committed.
--   3. The stored title and body are written in the STORE's language, so a
--      shopper reading the other language saw the wrong one. (Since
--      2026-09-14 the reader re-composes both from `data` —
--      `notificationTitleOf` / `notificationBodyOf` — so this file's English
--      strings are a fallback, never the rendered copy.)
--
-- ── What this file adds ─────────────────────────────────────────────────────
--   1. `public.notify_customer_on_order_status()` — SECURITY DEFINER trigger
--      function, owner postgres, search_path pinned.
--   2. Trigger `orders_notify_customer_status`: AFTER UPDATE ON public.orders,
--      FOR EACH ROW, WHEN (OLD.status IS DISTINCT FROM NEW.status).
--   3. Index `idx_notifications_user_created` on notifications (user_id,
--      created_at DESC), which the dedupe probe below and the app's own
--      "my notifications" query both need. `notifications` has had no index
--      but its primary key (20260314_init_schema.sql:345-354).
--
-- No column, table, policy, RPC or grant is changed. INSERT ON orders is NOT
-- covered on purpose: a new order already notifies the store, and that path is
-- untouched.
--
-- ── The rules the function follows ──────────────────────────────────────────
--   Recipient   `orders.user_id`. Nothing is written when it is NULL or blank,
--               when it is not a uuid (legacy Firebase uids exist: user_id is
--               TEXT, 20260316_fix_owner_id_type.sql) or when no
--               `public.users` row holds it — `notifications.user_id` is
--               `uuid NOT NULL REFERENCES public.users(id)`, so a missing row
--               would be a 23503, not a notification.
--   Self        Nothing is written when the person who made the change IS the
--               customer (`auth.uid()` = `user_id`), so a shopper who cancels
--               their own order is not told about it. The comparison is on
--               TEXT, because `orders.user_id` is TEXT and `auth.uid()` is
--               uuid (trap 6). `auth.uid()` is NULL for cron, service_role and
--               the SQL editor: it is collapsed to `''` and the skip requires
--               a non-blank actor, so a NULL falls through to "notify" rather
--               than silently skipping. (`NULL <> user_id` would have made the
--               IF false and skipped — the mirror image of the bug
--               20260914_fix_notification_rpc_types.sql fixed with
--               IS DISTINCT FROM.)
--   Type        'orderStatusUpdate', the spelling the client already writes
--               (`NotificationType.orderStatusUpdate.name`), and
--               'orderCancelled' when the new status is `cancelled`.
--               `NotificationModel.parseType` folds both.
--   Row shape   Identical to what `marketplace_create_notification` writes:
--               id gen_random_uuid(), is_read FALSE,
--               created_at timezone('utc', now()), data jsonb. A row this
--               trigger writes is indistinguishable from a client row.
--   Dedupe      Nothing is written when a notification for the same recipient,
--               the same `data->>'order_id'`, the same `data->>'status'` and a
--               type in the status family was created in the last 2 minutes.
--               ⚠ The family (`orderstatusupdate` OR `ordercancelled`), not
--               type equality: the client writes 'orderStatusUpdate' with
--               status `cancelled` where this trigger writes 'orderCancelled',
--               and an equality match would miss exactly the pair it is meant
--               to catch.
--               ⚠ This window is one-sided. The trigger fires INSIDE the
--               status UPDATE, so it always writes FIRST; it cannot stop the
--               client's later `marketplace_create_notification` row, whose id
--               differs, so `ON CONFLICT (id)` does not collide. With both
--               writers live the shopper can see TWO rows for one change. The
--               client's call in `applyStoreOrderStatus` must be retired in
--               the release that applies this file (reports/backend.md).
--   Never fails The payload build and the insert sit in a block whose
--               EXCEPTION handler swallows everything with a WARNING and falls
--               through to RETURN NEW. A status change succeeds even when no
--               notification is written: RLS, a dropped column, a bad locale,
--               a deleted user row — none of them can fail the UPDATE.
--   RLS         `notifications` carries `notifications_own`
--               (FOR ALL USING auth.uid() = user_id, init:584), so an INVOKER
--               insert for somebody else would be 42501. The function is
--               SECURITY DEFINER owned by postgres, and `public.notifications`
--               is owned by postgres, so the insert runs as the table owner
--               and non-FORCED RLS does not apply to it. The owner is pinned
--               below; without that the claim is not true on a fresh database.
--
-- ── Apply order ─────────────────────────────────────────────────────────────
-- Needs only applied files (orders, notifications, stores, users as they stand
-- today). Independent of every pending migration: it adds no column and reads
-- none that another pending file adds.
--   · 20260922_pos_close_tab.sql — either order applies cleanly. Applied
--     BEFORE 20260922, `pos_close_tab` / `pos_cancel_tab` notify the customer
--     from their first call; applied after, the tabs they already closed are
--     not notified retroactively (the trigger has no backfill, by design).
-- While this file is unapplied: every status write that is not
-- `applyStoreOrderStatus` still notifies nobody, including the café till.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ───────────────────────────────────────────────────────
-- Abort with the list rather than create half of this against a schema that
-- cannot carry it.
DO $$
DECLARE
  v_missing TEXT[] := ARRAY[]::TEXT[];
  v_pair TEXT;
BEGIN
  FOREACH v_pair IN ARRAY ARRAY[
    -- orders (20260314_init_schema.sql, 20260318_marketplace_reliability.sql)
    'orders.id', 'orders.user_id', 'orders.store_id', 'orders.order_number',
    'orders.status', 'orders.order_type', 'orders.metadata',
    -- notifications (20260314_init_schema.sql)
    'notifications.id', 'notifications.user_id', 'notifications.title',
    'notifications.body', 'notifications.type', 'notifications.is_read',
    'notifications.data', 'notifications.created_at',
    -- stores / users (20260314_init_schema.sql)
    'stores.id', 'stores.business_name', 'users.id'
  ]
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public'
        AND table_name = split_part(v_pair, '.', 1)
        AND column_name = split_part(v_pair, '.', 2)
    ) THEN
      v_missing := v_missing || v_pair;
    END IF;
  END LOOP;

  IF array_length(v_missing, 1) IS NOT NULL THEN
    RAISE EXCEPTION
      'Cannot apply 20260924_notify_customer_on_order_status: missing %',
      array_to_string(v_missing, ', ');
  END IF;
END $$;

-- Second guard: NOTICE only. These do not stop the file; they tell the CTO
-- what the run will mean.
DO $$
DECLARE
  v_type TEXT;
BEGIN
  SELECT data_type INTO v_type
  FROM information_schema.columns
  WHERE table_schema = 'public' AND table_name = 'notifications'
    AND column_name = 'user_id';
  IF v_type IS DISTINCT FROM 'uuid' THEN
    RAISE NOTICE 'notifications.user_id is % (expected uuid); the uuid guard in the trigger still applies.', v_type;
  END IF;

  SELECT data_type INTO v_type
  FROM information_schema.columns
  WHERE table_schema = 'public' AND table_name = 'orders'
    AND column_name = 'user_id';
  IF v_type IS DISTINCT FROM 'text' THEN
    RAISE NOTICE 'orders.user_id is % (expected text); the text comparison below still applies.', v_type;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'marketplace_create_notification'
  ) THEN
    RAISE NOTICE 'marketplace_create_notification is absent: the client write this trigger dedupes against does not exist here.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = 'notifications'
      AND c.relrowsecurity AND NOT c.relforcerowsecurity
  ) THEN
    RAISE NOTICE 'notifications has RLS off, or FORCE ROW LEVEL SECURITY on. With FORCE on, the definer insert below is subject to notifications_own and will be refused (and swallowed with a warning).';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgrelid = 'public.orders'::regclass AND NOT tgisinternal
      AND tgname = 'orders_guard_status'
  ) THEN
    RAISE NOTICE 'orders_guard_status is absent (20260918_order_status_server_only.sql): a shopper can still PATCH their own order status, and this trigger would notify them of it — except that the self-change skip covers exactly that case.';
  END IF;
END $$;


-- ── 2. The index the dedupe probe reads ────────────────────────────────────
-- notifications had no index but its primary key, so the probe below would be
-- a sequential scan on every status change, inside the writer's transaction.
CREATE INDEX IF NOT EXISTS idx_notifications_user_created
  ON public.notifications (user_id, created_at DESC);


-- ── 3. The trigger function ────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.notify_customer_on_order_status()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  -- The same pattern marketplace_create_notification and pos_close_tab use.
  c_uuid CONSTANT TEXT :=
    '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  v_customer_text TEXT;
  v_customer      UUID;
  v_actor         TEXT;
  v_status        TEXT;
  v_previous      TEXT;
  v_reference     TEXT;
  v_store_name    TEXT;
  v_order_type    TEXT;
  v_table_text    TEXT;
  v_table_id      TEXT;
  v_is_cafe       BOOLEAN;
  v_type          TEXT;
  v_title         TEXT;
  v_body          TEXT;
  v_words         TEXT;
  v_data          JSONB;
BEGIN
  -- Everything below is inside one block whose handler swallows any error: a
  -- status change must succeed even when no notification is written. RETURN
  -- NEW is outside it, so the handler still returns the row.
  BEGIN
    -- ── Recipient ──
    v_customer_text := lower(btrim(COALESCE(NEW.user_id, '')));
    IF v_customer_text = '' THEN
      RETURN NEW;                      -- a guest / till order: nobody to tell
    END IF;
    IF v_customer_text !~ c_uuid THEN
      RAISE WARNING 'notify_customer_on_order_status: order % has a non-uuid user_id; no notification written.', NEW.id;
      RETURN NEW;                      -- legacy Firebase uid
    END IF;
    v_customer := v_customer_text::uuid;

    -- notifications.user_id references public.users(id): without the row the
    -- insert would be 23503.
    IF NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_customer) THEN
      RAISE WARNING 'notify_customer_on_order_status: no public.users row for % (order %); no notification written.', v_customer, NEW.id;
      RETURN NEW;
    END IF;

    -- ── The person who made the change ──
    -- auth.uid() is NULL for cron, service_role and the SQL editor. A NULL
    -- must NOT skip, so it is collapsed to '' and the skip below requires a
    -- non-blank actor: no unknown actor is ever mistaken for the customer.
    -- (Both sides are already lower(btrim(...)) and v_customer_text has passed
    -- the uuid regex, so plain = is the whole comparison.) A malformed
    -- request.jwt.claims makes auth.uid() raise 22P02; the outer handler turns
    -- that into a warning and the status change still succeeds.
    v_actor := lower(btrim(COALESCE(auth.uid()::text, '')));
    IF v_actor <> '' AND v_actor = v_customer_text THEN
      RETURN NEW;                      -- the shopper changed their own order
    END IF;

    -- ── The change ──
    v_status   := lower(btrim(COALESCE(NEW.status, '')));
    v_previous := lower(btrim(COALESCE(OLD.status, '')));
    IF v_status = '' THEN
      RETURN NEW;                      -- nothing true to say
    END IF;

    -- ── Dedupe: the client write and this trigger must not both show ──
    -- The family, not type equality (see the header).
    IF EXISTS (
      SELECT 1
      FROM public.notifications n
      WHERE n.user_id = v_customer
        AND n.created_at >= now() - INTERVAL '2 minutes'
        AND lower(btrim(COALESCE(n.type, ''))) IN ('orderstatusupdate', 'ordercancelled')
        AND n.data->>'order_id' = NEW.id::text
        AND lower(btrim(COALESCE(n.data->>'status', ''))) = v_status
    ) THEN
      RETURN NEW;
    END IF;

    -- ── The payload ──
    -- order_number is DEFAULT '' and legacy rows carry none; the id is then
    -- the only handle, exactly as the client falls back
    -- (order_fulfilment.dart) so the title never reads "Order  update".
    v_reference := COALESCE(NULLIF(btrim(COALESCE(NEW.order_number, '')), ''),
                            NEW.id::text);

    SELECT COALESCE(btrim(s.business_name), '')
      INTO v_store_name
    FROM public.stores s
    WHERE s.id = NEW.store_id;
    v_store_name := COALESCE(v_store_name, '');

    v_order_type := lower(btrim(COALESCE(NEW.order_type, '')));

    -- Table id: COALESCE of both spellings behind the uuid regex inside a
    -- CASE, so 22P02 is impossible (the shape cafe_zone_revenue uses).
    v_table_text := NULLIF(btrim(COALESCE(NEW.metadata->>'table_id',
                                          NEW.metadata->>'tableId', '')), '');
    v_table_id := CASE
                    WHEN v_table_text IS NOT NULL AND lower(v_table_text) ~ c_uuid
                      THEN lower(v_table_text)
                    ELSE NULL
                  END;

    -- The café test of pos_set_order_status / pos_close_tab /
    -- CoffeeShopService._isInStoreRow.
    v_is_cafe := v_order_type = 'in_store'
              OR COALESCE(NEW.metadata->>'source', '') = 'pos_in_store'
              OR v_table_text IS NOT NULL;

    -- APPLY GATE (see the header): this is the one line to change to
    --   v_type := 'orderStatusUpdate';
    -- if messaging has not branched notificationOrderCancelledBody first.
    v_type := CASE WHEN v_status = 'cancelled'
                   THEN 'orderCancelled'
                   ELSE 'orderStatusUpdate'
              END;

    -- A short neutral ENGLISH fallback, for a client that cannot localise.
    -- Every current reader re-composes the copy from `data` instead
    -- (notificationTitleOf / notificationBodyOf, chat_sections.dart), which is
    -- why these sentences may be plain.
    v_words := replace(v_status, '_', ' ');
    IF v_status = 'cancelled' THEN
      v_title := 'Order ' || v_reference || ' cancelled';
      v_body  := 'Your order was cancelled.';
    ELSE
      v_title := 'Order ' || v_reference || ' update';
      v_body  := 'Your order is now ' || v_words || '.';
    END IF;

    -- The contract. `status` is what the client renders from; the keys are the
    -- snake_case spellings NotificationModel.fromMap reads. route_name is
    -- carried because fromMap prefers data.route_name over the per-type
    -- default, and the default for 'orderCancelled' is the STORE's
    -- /OrderDetail.
    v_data := jsonb_strip_nulls(jsonb_build_object(
      'order_id',          NEW.id::text,
      'order_number',      v_reference,
      'status',            v_status,
      'previous_status',   v_previous,
      'store_id',          NEW.store_id::text,
      'store_name',        v_store_name,
      'order_type',        v_order_type,
      'table_id',          CASE WHEN v_is_cafe THEN v_table_id ELSE NULL END,
      'related_entity_id', NEW.id::text,
      'route_name',        '/UserOrders',
      'source',            'orders_status_trigger',
      'changed_by',        NULLIF(v_actor, ''),
      'changed_at',        to_char(timezone('utc', now()),
                                   'YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ));

    -- Same column list, same defaults, same created_at expression as
    -- marketplace_create_notification, so the row is indistinguishable.
    INSERT INTO public.notifications (
      id, user_id, title, body, type, is_read, data, created_at
    )
    VALUES (
      gen_random_uuid(),
      v_customer,
      v_title,
      v_body,
      v_type,
      FALSE,
      v_data,
      timezone('utc', now())
    );

  EXCEPTION WHEN OTHERS THEN
    -- Never fail the status change. SQLSTATE and the message, never the row.
    RAISE WARNING 'notify_customer_on_order_status: order % (% -> %) not notified: % (%)',
      NEW.id,
      COALESCE(OLD.status, ''),
      COALESCE(NEW.status, ''),
      SQLERRM,
      SQLSTATE;
  END;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.notify_customer_on_order_status() IS
  'AFTER UPDATE ON orders (status changed): writes the customer''s notification (type orderStatusUpdate, or orderCancelled for a cancel) with the status contract in data. Skips a null/non-uuid/unknown recipient, a change made by the customer themself, and a duplicate of the client write inside 2 minutes. Any error is a WARNING: it can never fail the status change. 20260924_notify_customer_on_order_status.sql';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.notify_customer_on_order_status() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on notify_customer_on_order_status; verify manually. Without owner postgres the definer insert is subject to notifications_own and every notification degrades to a warning.';
END $$;

-- A trigger function is never called from the API. EXECUTE is checked when the
-- trigger is created, not when it fires, so closing it costs nothing.
REVOKE ALL ON FUNCTION public.notify_customer_on_order_status() FROM PUBLIC;
DO $$
BEGIN
  EXECUTE 'REVOKE ALL ON FUNCTION public.notify_customer_on_order_status() FROM anon, authenticated';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Roles anon/authenticated not present; skipped the REVOKE.';
END $$;


-- ── 4. The trigger ─────────────────────────────────────────────────────────
-- AFTER, so a failed status write notifies nobody; per row; and only when the
-- status actually moved, so a PATCH that rewrites the same word is silent.
DROP TRIGGER IF EXISTS orders_notify_customer_status ON public.orders;
CREATE TRIGGER orders_notify_customer_status
  AFTER UPDATE ON public.orders
  FOR EACH ROW
  WHEN (OLD.status IS DISTINCT FROM NEW.status)
  EXECUTE FUNCTION public.notify_customer_on_order_status();


-- ── 5. Closing assertion ───────────────────────────────────────────────────
DO $$
DECLARE
  v_count INTEGER;
  v_secdef BOOLEAN;
  v_owner TEXT;
  v_config TEXT[];
  v_enabled "char";
  v_type SMALLINT;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'notify_customer_on_order_status';
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'Expected exactly one notify_customer_on_order_status, found %', v_count;
  END IF;

  SELECT p.prosecdef, pg_get_userbyid(p.proowner), p.proconfig
    INTO v_secdef, v_owner, v_config
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'notify_customer_on_order_status';

  IF NOT v_secdef THEN
    RAISE EXCEPTION 'notify_customer_on_order_status is not SECURITY DEFINER';
  END IF;
  IF v_owner <> 'postgres' THEN
    RAISE NOTICE 'notify_customer_on_order_status is owned by % (expected postgres): fix the owner or notifications degrade to warnings.', v_owner;
  END IF;
  IF v_config IS NULL
     OR NOT EXISTS (SELECT 1 FROM unnest(v_config) c WHERE c LIKE 'search\_path=%') THEN
    RAISE EXCEPTION 'notify_customer_on_order_status has no pinned search_path';
  END IF;

  SELECT tgenabled, tgtype INTO v_enabled, v_type
  FROM pg_trigger
  WHERE tgrelid = 'public.orders'::regclass
    AND NOT tgisinternal
    AND tgname = 'orders_notify_customer_status';
  IF v_enabled IS NULL THEN
    RAISE EXCEPTION 'Trigger orders_notify_customer_status was not created';
  END IF;
  IF v_enabled <> 'O' THEN
    RAISE EXCEPTION 'Trigger orders_notify_customer_status is not enabled (tgenabled %)', v_enabled;
  END IF;
  -- ROW (1) + UPDATE (16) = 17; BEFORE would add 2, INSERT 4, DELETE 8.
  IF v_type <> 17 THEN
    RAISE EXCEPTION 'Trigger orders_notify_customer_status has tgtype % (expected 17 = AFTER UPDATE FOR EACH ROW)', v_type;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_class WHERE relname = 'idx_notifications_user_created'
  ) THEN
    RAISE EXCEPTION 'idx_notifications_user_created was not created';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. The function: definer, owner, pinned search_path, no client EXECUTE:
--      SELECT p.oid::regprocedure AS fn, p.prosecdef, pg_get_userbyid(p.proowner) AS owner,
--             p.proconfig, p.proacl
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public' AND p.proname = 'notify_customer_on_order_status';
--    Expect prosecdef true, owner postgres, proconfig {search_path=public, pg_temp},
--    and an ACL naming postgres only (or NULL after the REVOKE of a default ACL).
--
-- 2. The trigger, beside every other trigger on orders:
--      SELECT tgname, tgenabled, tgtype, pg_get_triggerdef(oid)
--      FROM pg_trigger WHERE tgrelid = 'public.orders'::regclass AND NOT tgisinternal
--      ORDER BY tgname;
--    Expect orders_notify_customer_status, tgenabled 'O', tgtype 17, and its
--    definition carrying WHEN (old.status IS DISTINCT FROM new.status).
--
-- 3. The last ten status notifications with their data (the contract, as
--    stored):
--      SELECT n.id, n.user_id, n.type, n.title, n.body, n.is_read, n.created_at,
--             n.data
--      FROM public.notifications n
--      WHERE lower(btrim(COALESCE(n.type, ''))) IN ('orderstatusupdate', 'ordercancelled')
--      ORDER BY n.created_at DESC
--      LIMIT 10;
--    A trigger row carries data.source = 'orders_status_trigger'; a client row
--    does not, and carries no store_id / store_name / order_type.
--
-- 4. THE DOUBLE-SHOW PROBE. Rows for one (recipient, order, status) written
--    within two minutes of each other, grouped by type. Any group with
--    total > 1 is a shopper seeing one change twice — i.e. an app build in the
--    field still writing from applyStoreOrderStatus:
--      SELECT n.user_id,
--             n.data->>'order_id'  AS order_id,
--             n.data->>'status'    AS status,
--             count(*)                                     AS total,
--             count(*) FILTER (WHERE n.data->>'source' = 'orders_status_trigger') AS from_trigger,
--             count(*) FILTER (WHERE n.data->>'source' IS NULL)                   AS from_client,
--             string_agg(DISTINCT n.type, ', ')             AS types,
--             min(n.created_at)                            AS first_at,
--             max(n.created_at)                            AS last_at
--      FROM public.notifications n
--      WHERE lower(btrim(COALESCE(n.type, ''))) IN ('orderstatusupdate', 'ordercancelled')
--        AND n.created_at >= now() - INTERVAL '7 days'
--        AND n.data->>'order_id' IS NOT NULL
--      GROUP BY 1, 2, 3
--      HAVING count(*) > 1
--         AND max(n.created_at) - min(n.created_at) < INTERVAL '2 minutes'
--      ORDER BY last_at DESC;
--    Expect 0 rows once the client write is retired.
--
-- 5. Recipients this trigger will SKIP, so the silence is explained before it
--    is reported as a bug (informational, no write). The uuid cast lives
--    in the SELECT list of a MATERIALIZED CTE whose WHERE has already applied
--    the regex — a qual is evaluated before the target list, and MATERIALIZED
--    stops the cast being inlined into the outer query, so a legacy non-uuid
--    user_id can never be cast. (A `count(*) FILTER (...)` does NOT stop the
--    cast from being evaluated, which is why this is not one flat query.)
--      WITH o AS MATERIALIZED (
--        SELECT lower(btrim(COALESCE(user_id, ''))) AS uid FROM public.orders
--      ), valid AS MATERIALIZED (
--        SELECT uid::uuid AS id FROM o
--        WHERE uid ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
--      )
--      SELECT (SELECT count(*) FROM o WHERE uid = '') AS no_customer,
--             (SELECT count(*) FROM o
--               WHERE uid <> ''
--                 AND uid !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') AS legacy_uid,
--             (SELECT count(*) FROM valid v
--               WHERE NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v.id)) AS no_user_row;
--
-- 6. The index is there and is the one the probe uses:
--      SELECT indexname, indexdef FROM pg_indexes
--      WHERE schemaname = 'public' AND tablename = 'notifications';
--      EXPLAIN SELECT 1 FROM public.notifications n
--      WHERE n.user_id = '00000000-0000-0000-0000-000000000000'::uuid
--        AND n.created_at >= now() - INTERVAL '2 minutes';
--    Expect an Index Scan / Bitmap Index Scan on idx_notifications_user_created
--    (a tiny table may still plan a Seq Scan, which is not a failure).
--
-- 7. RLS is on and not FORCED, so the definer insert is not filtered:
--      SELECT relname, relrowsecurity, relforcerowsecurity
--      FROM pg_class WHERE oid = 'public.notifications'::regclass;
--    Expect (true, false). With relforcerowsecurity true, every notification
--    this trigger writes becomes a warning instead.
--
-- 8. A dry run as the store owner, rolled back (nothing lasts). Replace the
--    two placeholders and run the whole block at once:
--      BEGIN;
--      SELECT set_config('request.jwt.claims',
--                        json_build_object('sub', '<store owner uuid>', 'role', 'authenticated')::text, true);
--      UPDATE public.orders SET status = 'preparing' WHERE id = '<order uuid>';
--      SELECT type, title, body, data FROM public.notifications
--      WHERE data->>'order_id' = '<order uuid>' ORDER BY created_at DESC LIMIT 1;
--      ROLLBACK;
--    Expect one row, type orderStatusUpdate, data.status = 'preparing',
--    data.previous_status = the word before, data.source =
--    'orders_status_trigger', data.changed_by = the owner uuid.
--    Run as postgres (no set_config) and data.changed_by is absent.
--
-- 9. The self-change skip, rolled back. Same block with the SHOPPER's uuid in
--    'sub' and status 'cancelled':
--      Expect NO new notification row — the shopper cancelled their own order.
--
-- 10. The dedupe, rolled back. Insert a client-shaped row first, then move the
--     status to the same word:
--      BEGIN;
--      INSERT INTO public.notifications (user_id, title, body, type, data)
--      VALUES ('<shopper uuid>'::uuid, 'Order X update', 'Your order status changed.',
--              'orderStatusUpdate',
--              jsonb_build_object('order_id', '<order uuid>', 'status', 'ready'));
--      UPDATE public.orders SET status = 'ready' WHERE id = '<order uuid>';
--      SELECT count(*) FROM public.notifications
--      WHERE data->>'order_id' = '<order uuid>' AND data->>'status' = 'ready';
--      ROLLBACK;
--     Expect 1, not 2. Repeat with type 'orderCancelled' and status
--     'cancelled' to exercise the family match.
--
-- SIGNED-IN TESTS (writes; not read-only):
--   a. From the store dashboard, move an order pending -> preparing ->
--      out_for_delivery. The shopper's inbox shows one row per step, in the
--      READER's language, and the OS banner matches it.
--   b. From the café till, tap Preparing then Ready (pos_set_order_status).
--      Before this file the shopper got nothing; now each tap lands.
--   c. Close a tab (pos_close_tab, 20260922) for a signed-in shopper: one
--      'completed' notification.
--   d. As the shopper, cancel your own order: NO notification to yourself, and
--      the store still gets its own row from the shopper's client.
--   e. Store cancels: the shopper gets one row. Read it in Arabic and in
--      English and confirm the copy is the reader's language, not the store's.
--      ⚠ This is the APPLY GATE case: with notificationOrderCancelledBody
--      unbranched it reads "The shopper cancelled this order."
--   f. Turn the store's phone to airplane mode, move a status from the web
--      dashboard instead, and confirm the shopper is still told (hole 2).
--   g. An order with no user_id (a guest tab): the status moves, nothing is
--      written, and the postgres log carries no warning.
-- ============================================================
