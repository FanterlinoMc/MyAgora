-- ============================================================
-- 20260924_notify_store_on_new_order.sql
-- ============================================================
-- The store's "an order arrived" notification becomes a fact of the INSERT
-- itself, written by the database in the same transaction as the order,
-- whoever placed it. The café gains the notification it never had: a round.
--
-- NOT APPLIED. The CTO approves this file on its own.
--
-- Sibling of 20260924_notify_customer_on_order_status.sql: same guard and
-- assertion structure, same envelope-free trigger style, same "never fail the
-- write" handler, same dedupe idea, same SECURITY DEFINER / owner postgres /
-- pinned search_path, same read-only checks at the bottom. That file notifies
-- the CUSTOMER of a status change; this one notifies the STORE of a new order
-- and of a new café round.
--
-- ── What happens today (the gap this closes) ────────────────────────────────
-- The notification audit (messaging, 2026-09-24) proved:
--
--   1. The store's whole order queue is written by the BUYER's device.
--      `_notifyStore` (lib/ui/checkout/checkout.dart) calls
--      `sendNewOrderNotification` AFTER `marketplace_checkout` has already
--      committed, and swallows every error ("Order placed but the store was
--      not notified"). A shopper who closes the tab, loses the network, or
--      whose `stores` read fails, places an order the owner is never told
--      about. The money is in the database; the notification is not.
--   2. A café tab opened by a QR guest notifies NOBODY. `pos_submit_order`
--      writes the order server-side and no client calls
--      `sendNewOrderNotification` for it.
--   3. A new ROUND at an occupied table notifies nobody either. The only café
--      "notifications" are an in-memory list in
--      lib/systems/pos/notification_panel.dart, which exists solely while
--      /ManageTables is on screen: close the screen and the record is gone.
--   4. An owner ordering from their OWN shop gets a "new order" notification
--      about their own purchase (nothing filters that today).
--
-- ── What this file adds ─────────────────────────────────────────────────────
--   1. `public.notify_store_on_new_order()` — SECURITY DEFINER trigger
--      function, owner postgres, search_path pinned.
--   2. Trigger `orders_notify_store_new_order`: AFTER INSERT ON public.orders,
--      FOR EACH ROW.
--   3. `public.notify_store_on_cafe_round()` — the same, for a round.
--   4. Trigger `cafe_rounds_notify_store_round`: AFTER INSERT ON
--      public.cafe_rounds, FOR EACH ROW, WHEN (NEW.cancelled_at IS NULL).
--      ⚠ CREATED ONLY IF `public.cafe_rounds` EXISTS. See "Apply order".
--   5. Index `idx_notifications_user_created` on notifications
--      (user_id, created_at DESC) — the same index
--      20260924_notify_customer_on_order_status.sql creates, by the same name
--      and definition, because either file may be applied first and both
--      dedupe probes read it. `notifications` has had no index but its primary
--      key (20260314_init_schema.sql:345-354).
--
-- No column, table, policy, RPC or grant is changed. UPDATE ON orders is NOT
-- covered here: that is the sibling file's job.
--
-- **This file is idempotent and meant to be re-runnable**: CREATE OR REPLACE
-- for both functions, DROP TRIGGER IF EXISTS before each CREATE TRIGGER,
-- CREATE INDEX IF NOT EXISTS. Applying it before `20260920_cafe_rounds.sql`
-- and re-running it afterwards is the supported path, and is how the round
-- trigger gets created.
--
-- ── The rules both functions follow ─────────────────────────────────────────
--   Recipient   `stores.owner_id` of the order's / round's store. Nothing is
--               written when it is NULL or blank, when it is not a uuid
--               (owner_id is TEXT since 20260316_fix_owner_id_type.sql and
--               legacy Firebase uids exist) or when no `public.users` row
--               holds it — `notifications.user_id` is
--               `uuid NOT NULL REFERENCES public.users(id)`, so a missing row
--               would be a 23503, not a notification.
--   Own shop    Nothing is written when the BUYER is the owner
--               (`orders.user_id` = `stores.owner_id`): an owner ordering from
--               their own shop is told about their own purchase today, which
--               the audit found. The comparison is on TEXT: both columns are
--               TEXT.
--   Own action  Nothing is written when the person who made the write IS the
--               owner (`auth.uid()` = `owner_id`, and for a round also
--               `cafe_rounds.submitted_by` = `owner_id`): the owner at the
--               till does not need to be told what they just pressed. As in
--               the sibling file, `auth.uid()` is NULL for cron, service_role
--               and the SQL editor, so it is collapsed to `''` and the skip
--               requires a NON-BLANK actor — a NULL falls through to "notify"
--               rather than silently skipping (`NULL <> owner` would have made
--               the IF false and skipped, the mirror image of the bug
--               20260914_fix_notification_rpc_types.sql fixed with
--               IS DISTINCT FROM).
--   Types       'newOrder' — the spelling the client already writes
--               (`NotificationType.newOrder.name`), which
--               `NotificationModel.parseType` folds ('neworder').
--               'cafeRoundSent' — NEW. `parseType` does NOT know it yet, so
--               until messaging adds it the row folds to `general`: the stored
--               English title and body are printed verbatim, the glyph is the
--               bell, the row obeys `filters.showGeneralNotifications`, and
--               the tap still lands on the floor, because `_resolveTarget`
--               falls through to `clowdGo(data.route_name)` for a route it
--               does not know by name (`_normalizeNamedRoute` returns null for
--               any '/...' outside its six). Reported to messaging.
--               ⚠ 'newOrder' is NOT reused for a round: `_resolveTarget` sends
--               every `newOrder` with an order id to `/OrderDetail` BEFORE it
--               looks at the stored route, so a round typed 'newOrder' could
--               never open the floor, and `notificationBodyOf` would compose
--               it from `customer_name` + `total_amount`, which is the order's
--               copy, not the round's.
--   Row shape   Identical to what `marketplace_create_notification` writes:
--               id gen_random_uuid(), is_read FALSE,
--               created_at timezone('utc', now()), data jsonb. A row these
--               triggers write is indistinguishable from a client row except
--               by `data.source`.
--   Dedupe      Nothing is written when a notification for the same recipient,
--               the same `data->>'order_id'` and a type in the new-order
--               family ('neworder', 'ordercreated') was created in the last
--               2 minutes; for a round, the same recipient and the same
--               `data->>'round_id'` within 2 minutes.
--               ⚠ The window has NO upper bound on purpose. Every writer
--               stores `timezone('utc', now())` into a timestamptz column, so
--               a non-UTC session skews stored values FORWARD; an upper bound
--               would silently stop matching.
--               ⚠ It is one-sided, exactly as in the sibling file. The trigger
--               fires INSIDE the INSERT, so it always writes FIRST; it cannot
--               stop the buyer's later `sendNewOrderNotification` row, whose
--               id is uuid v5 of '<order id>_new_order' and so never collides
--               with `gen_random_uuid()`. With both writers live the owner
--               sees TWO rows per order. `_notifyStore` in checkout.dart must
--               be retired in the release that applies this file
--               (reports/backend.md).
--   One event,  A café guest's FIRST round would otherwise produce two rows in
--   one row     one transaction: the tab's `orders` INSERT and round 1. The
--               round trigger therefore skips a round whose `round_number` is
--               1 or less WHEN a new-order row for that order already exists
--               for that owner inside the window — which is exactly the
--               same-transaction pair, because the `orders` row is inserted
--               first and is visible to the round trigger.
--               **The row a counter wants is the ORDER one**: "a tab opened"
--               is the same event as "its first round", it is the row that
--               matches a delivery order's row, and it carries the tab's
--               money and item count. Round rows then count only the EXTRA
--               sends, which is what the kitchen acts on.
--               A tab that was already open when rounds were applied
--               (`tab_predates_rounds`) has no fresh new-order row, so its
--               first round DOES notify — it is a real send, not a tab open.
--   Never fails The payload build and the insert sit in a block whose
--               EXCEPTION handler swallows everything with a WARNING and falls
--               through to RETURN NEW. An order and a round succeed even when
--               no notification is written: RLS, a dropped column, a deleted
--               user row — none of them can fail the INSERT.
--   RLS         `notifications` carries `notifications_own`
--               (FOR ALL USING auth.uid() = user_id, init:584), so an INVOKER
--               insert for somebody else would be 42501. Both functions are
--               SECURITY DEFINER owned by postgres, and `public.notifications`
--               is owned by postgres, so the insert runs as the table owner
--               and non-FORCED RLS does not apply to it. The owner is pinned
--               below; without that the claim is not true on a fresh database.
--
-- ── Apply order ─────────────────────────────────────────────────────────────
-- The ORDER half needs only applied files (orders, notifications, stores,
-- users, tables as they stand today).
-- The ROUND half needs `20260920_cafe_rounds.sql`, which is NOT applied
-- (CLAUDE.md: the five 20260920_* / 20260921_cafe_trade_read files are not
-- applied). So:
--   · Apply AFTER 20260920_cafe_rounds.sql and both halves land in one run;
--   · or apply NOW and RE-RUN this same file after 20260920_cafe_rounds.sql.
--     The file is idempotent. On the first run it prints
--     "public.cafe_rounds does not exist ..." and creates the order half only;
--     the round half does not exist and no round is notified (the floor
--     screen's in-memory list stays the only record, as today).
--   · 20260924_notify_customer_on_order_status.sql — independent, either
--     order. Both create `idx_notifications_user_created` with
--     IF NOT EXISTS, by the same name and definition.
--   · 20260922_pos_close_tab.sql — independent, either order. It writes no
--     orders row and no round, so it neither triggers nor is triggered by
--     this file.
-- While this file is unapplied: the store's queue depends on the shopper's
-- phone finishing one extra RPC after checkout, a QR guest's tab notifies
-- nobody, and a new round notifies nobody.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ───────────────────────────────────────────────────────
-- Abort with the list rather than create half of this against a schema that
-- cannot carry it. `cafe_rounds` is deliberately NOT here: the round half is
-- conditional, not required.
DO $$
DECLARE
  v_missing TEXT[] := ARRAY[]::TEXT[];
  v_pair TEXT;
BEGIN
  FOREACH v_pair IN ARRAY ARRAY[
    -- orders (20260314_init_schema.sql, 20260318_marketplace_reliability.sql)
    'orders.id', 'orders.user_id', 'orders.store_id', 'orders.order_number',
    'orders.status', 'orders.order_type', 'orders.total_price', 'orders.items',
    'orders.metadata',
    -- notifications (20260314_init_schema.sql)
    'notifications.id', 'notifications.user_id', 'notifications.title',
    'notifications.body', 'notifications.type', 'notifications.is_read',
    'notifications.data', 'notifications.created_at',
    -- stores / users / tables (20260314_init_schema.sql)
    'stores.id', 'stores.owner_id', 'stores.business_name',
    'users.id',
    'tables.id', 'tables.table_number'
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
      'Cannot apply 20260924_notify_store_on_new_order: missing %',
      array_to_string(v_missing, ', ');
  END IF;
END $$;

-- Second guard: NOTICE only. These do not stop the file; they tell the CTO
-- what the run will mean.
DO $$
DECLARE
  v_type TEXT;
  v_missing TEXT[] := ARRAY[]::TEXT[];
  v_pair TEXT;
BEGIN
  -- The round half, and what it needs.
  IF to_regclass('public.cafe_rounds') IS NULL THEN
    RAISE NOTICE 'public.cafe_rounds does not exist (20260920_cafe_rounds.sql is not applied): the ORDER half is created, the ROUND half is NOT. Re-run this same file after that migration to add it; the file is idempotent.';
  ELSE
    FOREACH v_pair IN ARRAY ARRAY[
      'cafe_rounds.id', 'cafe_rounds.order_id', 'cafe_rounds.store_id',
      'cafe_rounds.table_id', 'cafe_rounds.round_number', 'cafe_rounds.source',
      'cafe_rounds.submitted_by', 'cafe_rounds.sent_at',
      'cafe_rounds.cancelled_at', 'cafe_rounds.total_price'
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
        'public.cafe_rounds exists but is not the 20260920 shape: missing %',
        array_to_string(v_missing, ', ');
    END IF;
  END IF;

  SELECT data_type INTO v_type
  FROM information_schema.columns
  WHERE table_schema = 'public' AND table_name = 'notifications'
    AND column_name = 'user_id';
  IF v_type IS DISTINCT FROM 'uuid' THEN
    RAISE NOTICE 'notifications.user_id is % (expected uuid); the uuid guard in the triggers still applies.', v_type;
  END IF;

  SELECT data_type INTO v_type
  FROM information_schema.columns
  WHERE table_schema = 'public' AND table_name = 'stores'
    AND column_name = 'owner_id';
  IF v_type IS DISTINCT FROM 'text' THEN
    RAISE NOTICE 'stores.owner_id is % (expected text); the text comparisons below still apply.', v_type;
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
    RAISE NOTICE 'notifications has RLS off, or FORCE ROW LEVEL SECURITY on. With FORCE on, the definer inserts below are subject to notifications_own and will be refused (and swallowed with a warning).';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'pos_submit_order'
  ) THEN
    RAISE NOTICE 'pos_submit_order is absent (20260915_pos_submit_order.sql): a café tab is written by the client directly, which this trigger still notifies, but no round is ever written.';
  END IF;

  RAISE NOTICE 'REMINDER: _notifyStore in lib/ui/checkout/checkout.dart must be retired in the release that applies this file, or every delivery order writes TWO notifications (read-only check 4 below finds them).';
END $$;


-- ── 2. The index both dedupe probes read ───────────────────────────────────
-- Identical name and definition to 20260924_notify_customer_on_order_status.
-- Whichever file is applied first creates it; the other is a no-op.
CREATE INDEX IF NOT EXISTS idx_notifications_user_created
  ON public.notifications (user_id, created_at DESC);


-- ── 3. The order trigger function ──────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.notify_store_on_new_order()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  -- The same pattern marketplace_create_notification and pos_close_tab use.
  c_uuid CONSTANT TEXT :=
    '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  v_owner_text  TEXT;
  v_owner       UUID;
  v_store_name  TEXT;
  v_buyer       TEXT;
  v_actor       TEXT;
  v_status      TEXT;
  v_reference   TEXT;
  v_order_type  TEXT;
  v_table_text  TEXT;
  v_table_id    TEXT;
  v_table_no    TEXT;
  v_is_cafe     BOOLEAN;
  v_item_count  INTEGER;
  v_lines       INTEGER;
  v_total       NUMERIC;
  v_customer    TEXT;
  v_title       TEXT;
  v_body        TEXT;
  v_where       TEXT;
  v_data        JSONB;
BEGIN
  -- Everything below is inside one block whose handler swallows any error: an
  -- order must be placed even when no notification is written. RETURN NEW is
  -- outside it, so the handler still returns the row.
  BEGIN
    -- ── Recipient: the store's owner ──
    SELECT lower(btrim(COALESCE(s.owner_id, ''))),
           COALESCE(btrim(s.business_name), '')
      INTO v_owner_text, v_store_name
    FROM public.stores s
    WHERE s.id = NEW.store_id;

    IF v_owner_text IS NULL OR v_owner_text = '' THEN
      RETURN NEW;                        -- no store row, or no owner recorded
    END IF;
    IF v_owner_text !~ c_uuid THEN
      RAISE WARNING 'notify_store_on_new_order: store % has a non-uuid owner_id; order % not notified.', NEW.store_id, NEW.id;
      RETURN NEW;                        -- legacy Firebase uid
    END IF;
    v_owner := v_owner_text::uuid;

    -- notifications.user_id references public.users(id): without the row the
    -- insert would be 23503.
    IF NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_owner) THEN
      RAISE WARNING 'notify_store_on_new_order: no public.users row for owner % (order %); not notified.', v_owner, NEW.id;
      RETURN NEW;
    END IF;

    -- ── The owner's own purchase (the audit's finding 4) ──
    v_buyer := lower(btrim(COALESCE(NEW.user_id, '')));
    IF v_buyer <> '' AND v_buyer = v_owner_text THEN
      RETURN NEW;
    END IF;

    -- ── The owner's own action (the till) ──
    -- auth.uid() is NULL for cron, service_role and the SQL editor; collapsed
    -- to '' so an unknown actor is never mistaken for the owner. A malformed
    -- request.jwt.claims makes auth.uid() raise 22P02, which the outer handler
    -- turns into a warning while the order still succeeds.
    v_actor := lower(btrim(COALESCE(auth.uid()::text, '')));
    IF v_actor <> '' AND v_actor = v_owner_text THEN
      RETURN NEW;
    END IF;

    -- A row that arrives already cancelled has nothing to announce.
    v_status := lower(btrim(COALESCE(NEW.status, '')));
    IF v_status = 'cancelled' THEN
      RETURN NEW;
    END IF;

    -- ── Dedupe: the client write and this trigger must not both show ──
    -- The family ('neworder', 'ordercreated'), which is what parseType folds.
    IF EXISTS (
      SELECT 1
      FROM public.notifications n
      WHERE n.user_id = v_owner
        AND n.created_at >= now() - INTERVAL '2 minutes'
        AND lower(btrim(COALESCE(n.type, ''))) IN ('neworder', 'ordercreated')
        AND n.data->>'order_id' = NEW.id::text
    ) THEN
      RETURN NEW;
    END IF;

    -- ── The payload ──
    -- order_number is DEFAULT '' and legacy rows carry none; the id is then
    -- the only handle, exactly as the client falls back (checkout.dart), so
    -- the title never reads "New order ".
    v_reference := COALESCE(NULLIF(btrim(COALESCE(NEW.order_number, '')), ''),
                            NEW.id::text);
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

    IF v_is_cafe AND v_table_id IS NOT NULL THEN
      SELECT NULLIF(btrim(COALESCE(t.table_number, '')), '')
        INTO v_table_no
      FROM public.tables t
      WHERE t.id = v_table_id::uuid;
    END IF;

    -- What the row can honestly source. `items` is the jsonb the order was
    -- written with (marketplace_checkout / pos_submit_order both fill it);
    -- a quantity that is not a plain integer counts as 0, and if no quantity
    -- reads at all the number of LINES is the honest answer instead.
    SELECT COALESCE(SUM(CASE
                          WHEN btrim(COALESCE(e->>'quantity', '')) ~ '^[0-9]{1,6}$'
                            THEN (e->>'quantity')::INTEGER
                          ELSE 0
                        END), 0),
           count(*)
      INTO v_item_count, v_lines
    FROM jsonb_array_elements(
           CASE WHEN jsonb_typeof(NEW.items) = 'array'
                THEN NEW.items ELSE '[]'::jsonb END) AS e;
    IF COALESCE(v_item_count, 0) = 0 THEN
      v_item_count := COALESCE(v_lines, 0);
    END IF;

    -- GOODS ONLY, like orders.total_price itself: the delivery fee is a
    -- separate column and is not the store's takings (CLAUDE.md, Money).
    v_total := round(COALESCE(NEW.total_price, 0)::numeric, 2);

    -- The only name the ROW carries. A delivery order has none: the contact
    -- name lives on the shopper's device, which is why the key is absent
    -- rather than invented. Both spellings exist in the wild
    -- (20260921_delete_my_account.sql subtracts both).
    v_customer := NULLIF(btrim(COALESCE(NEW.metadata->>'customer_name',
                                        NEW.metadata->>'customerName', '')), '');

    -- A short neutral ENGLISH fallback, for a client that cannot localise.
    -- Every current reader re-composes the copy from `data`
    -- (notificationTitleOf / notificationBodyOf, chat_sections.dart).
    v_where := CASE WHEN v_is_cafe AND v_table_no IS NOT NULL
                    THEN ' at table ' || v_table_no
                    ELSE '' END;
    -- ⚠ The figures are claimed only when the row actually carries them.
    -- `marketplace_checkout` and both versions of `pos_submit_order` put
    -- `items` and `total_price` in the VALUES list of their INSERT, so they
    -- are readable here; a future writer that inserted a shell row and filled
    -- it afterwards would reach this trigger with nothing, and "0 item(s)
    -- worth 0.00 EGP" in an owner's inbox would be a fabricated figure.
    IF v_is_cafe THEN
      v_title := 'New tab ' || v_reference;
      v_body  := 'A tab was opened' || v_where
                 || CASE WHEN v_item_count > 0
                         THEN ': ' || v_item_count::text || ' item(s) worth '
                              || to_char(v_total, 'FM999999999.00') || ' EGP.'
                         ELSE '.' END;
    ELSE
      v_title := 'New order ' || v_reference;
      v_body  := COALESCE(v_customer || ' placed an order', 'An order arrived')
                 || CASE WHEN v_item_count > 0
                         THEN ': ' || v_item_count::text || ' item(s) worth '
                              || to_char(v_total, 'FM999999999.00') || ' EGP.'
                         ELSE '.' END;
    END IF;

    -- The contract. Keys are the snake_case spellings
    -- NotificationModel.fromMap reads. `total_amount`, not `total`: that is
    -- the key notificationBodyOf composes the owner's sentence from, and the
    -- key the client write already uses. route_name is carried because fromMap
    -- prefers data.route_name over the per-type default; for newOrder both are
    -- '/OrderDetail', and _resolveTarget forces that route anyway.
    v_data := jsonb_strip_nulls(jsonb_build_object(
      'order_id',          NEW.id::text,
      'order_number',      v_reference,
      'store_id',          NEW.store_id::text,
      'store_name',        NULLIF(v_store_name, ''),
      'order_type',        NULLIF(v_order_type, ''),
      'table_id',          CASE WHEN v_is_cafe THEN v_table_id ELSE NULL END,
      'table_number',      CASE WHEN v_is_cafe THEN v_table_no ELSE NULL END,
      'item_count',        NULLIF(v_item_count, 0),
      'total_amount',      v_total,
      'customer_name',     v_customer,
      'status',            NULLIF(v_status, ''),
      'related_entity_id', NEW.id::text,
      'route_name',        '/OrderDetail',
      'source',            'orders_insert_trigger',
      'created_by',        NULLIF(v_actor, ''),
      'created_at',        to_char(timezone('utc', now()),
                                   'YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ));

    -- Same column list, same defaults, same created_at expression as
    -- marketplace_create_notification, so the row is indistinguishable.
    INSERT INTO public.notifications (
      id, user_id, title, body, type, is_read, data, created_at
    )
    VALUES (
      gen_random_uuid(),
      v_owner,
      v_title,
      v_body,
      'newOrder',
      FALSE,
      v_data,
      timezone('utc', now())
    );

  EXCEPTION WHEN OTHERS THEN
    -- Never fail the order. SQLSTATE and the message, never the row.
    RAISE WARNING 'notify_store_on_new_order: order % (store %) not notified: % (%)',
      NEW.id,
      COALESCE(NEW.store_id::text, ''),
      SQLERRM,
      SQLSTATE;
  END;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.notify_store_on_new_order() IS
  'AFTER INSERT ON orders: writes the store owner''s notification (type newOrder) with the order contract in data. Skips a null/non-uuid/unknown owner, an owner buying from their own shop, an order the owner wrote themselves, an already-cancelled row, and a duplicate of the client write inside 2 minutes. Any error is a WARNING: it can never fail the order. 20260924_notify_store_on_new_order.sql';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.notify_store_on_new_order() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on notify_store_on_new_order; verify manually. Without owner postgres the definer insert is subject to notifications_own and every notification degrades to a warning.';
END $$;

-- A trigger function is never called from the API. EXECUTE is checked when the
-- trigger is created, not when it fires, so closing it costs nothing.
REVOKE ALL ON FUNCTION public.notify_store_on_new_order() FROM PUBLIC;
DO $$
BEGIN
  EXECUTE 'REVOKE ALL ON FUNCTION public.notify_store_on_new_order() FROM anon, authenticated';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Roles anon/authenticated not present; skipped the REVOKE.';
END $$;


-- ── 4. The round trigger function ──────────────────────────────────────────
-- Created even where public.cafe_rounds does not exist: a plpgsql body is
-- parsed when it first runs, and it only ever reads NEW.*, so it costs nothing
-- and the trigger can be attached by re-running this file later.

CREATE OR REPLACE FUNCTION public.notify_store_on_cafe_round()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_uuid CONSTANT TEXT :=
    '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  v_owner_text  TEXT;
  v_owner       UUID;
  v_store_name  TEXT;
  v_sender      TEXT;
  v_actor       TEXT;
  v_number      INTEGER;
  v_reference   TEXT;
  v_order_type  TEXT;
  v_buyer       TEXT;
  v_customer    TEXT;
  v_table_no    TEXT;
  v_round_total NUMERIC;
  v_source      TEXT;
  v_title       TEXT;
  v_body        TEXT;
  v_where       TEXT;
  v_data        JSONB;
BEGIN
  BEGIN
    -- ── Recipient: the store's owner ──
    SELECT lower(btrim(COALESCE(s.owner_id, ''))),
           COALESCE(btrim(s.business_name), '')
      INTO v_owner_text, v_store_name
    FROM public.stores s
    WHERE s.id = NEW.store_id;

    IF v_owner_text IS NULL OR v_owner_text = '' THEN
      RETURN NEW;
    END IF;
    IF v_owner_text !~ c_uuid THEN
      RAISE WARNING 'notify_store_on_cafe_round: store % has a non-uuid owner_id; round % not notified.', NEW.store_id, NEW.id;
      RETURN NEW;
    END IF;
    v_owner := v_owner_text::uuid;

    IF NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_owner) THEN
      RAISE WARNING 'notify_store_on_cafe_round: no public.users row for owner % (round %); not notified.', v_owner, NEW.id;
      RETURN NEW;
    END IF;

    -- ── The owner's own action ──
    -- The till: the owner sent this round themselves, either as the signed-in
    -- actor or as the recorded sender.
    v_sender := lower(btrim(COALESCE(NEW.submitted_by, '')));
    v_actor  := lower(btrim(COALESCE(auth.uid()::text, '')));
    IF (v_actor <> '' AND v_actor = v_owner_text)
       OR (v_sender <> '' AND v_sender = v_owner_text) THEN
      RETURN NEW;
    END IF;

    v_number := COALESCE(NEW.round_number, 1);

    -- ── Dedupe: the same round twice ──
    IF EXISTS (
      SELECT 1
      FROM public.notifications n
      WHERE n.user_id = v_owner
        AND n.created_at >= now() - INTERVAL '2 minutes'
        AND n.data->>'round_id' = NEW.id::text
    ) THEN
      RETURN NEW;
    END IF;

    -- ── One event, one row: the tab-opening round ──
    -- Round 1 of a tab that was just inserted is the SAME event as the order's
    -- own notification, which the orders trigger has already written in this
    -- transaction. The order's row is the one a counter wants (it carries the
    -- tab's money and item count), so the round is dropped, not the order.
    -- A tab that predates rounds has no fresh new-order row, so its first
    -- round still lands: that is a real send.
    IF v_number <= 1 AND EXISTS (
      SELECT 1
      FROM public.notifications n
      WHERE n.user_id = v_owner
        AND n.created_at >= now() - INTERVAL '2 minutes'
        AND lower(btrim(COALESCE(n.type, ''))) IN ('neworder', 'ordercreated')
        AND n.data->>'order_id' = NEW.order_id::text
    ) THEN
      RETURN NEW;
    END IF;

    -- ── The payload ──
    SELECT COALESCE(NULLIF(btrim(COALESCE(o.order_number, '')), ''),
                    o.id::text),
           lower(btrim(COALESCE(o.order_type, ''))),
           lower(btrim(COALESCE(o.user_id, ''))),
           NULLIF(btrim(COALESCE(o.metadata->>'customer_name',
                                 o.metadata->>'customerName', '')), '')
      INTO v_reference, v_order_type, v_buyer, v_customer
    FROM public.orders o
    WHERE o.id = NEW.order_id;
    v_reference := COALESCE(v_reference, NEW.order_id::text);

    -- The tab is the owner's own: they are drinking at their own café.
    IF v_buyer IS NOT NULL AND v_buyer <> '' AND v_buyer = v_owner_text THEN
      RETURN NEW;
    END IF;

    IF NEW.table_id IS NOT NULL THEN
      SELECT NULLIF(btrim(COALESCE(t.table_number, '')), '')
        INTO v_table_no
      FROM public.tables t
      WHERE t.id = NEW.table_id;
    END IF;

    -- Frozen at insert by pos_submit_order (v_round_total), so it is readable
    -- here. The round's LINES are inserted AFTER this row (they reference it),
    -- so no item count exists yet and none is claimed.
    v_round_total := round(COALESCE(NEW.total_price, 0)::numeric, 2);
    v_source := lower(btrim(COALESCE(NEW.source, '')));

    v_where := CASE WHEN v_table_no IS NOT NULL
                    THEN ' at table ' || v_table_no
                    ELSE '' END;
    v_title := CASE WHEN v_table_no IS NOT NULL
                    THEN 'New round at table ' || v_table_no
                    ELSE 'New round on tab ' || v_reference END;
    v_body := 'Round ' || v_number::text || ' was sent' || v_where
              || ' (' || to_char(v_round_total, 'FM999999999.00') || ' EGP).';

    -- `source` is the WRITER, as in the sibling file and its double-show
    -- probe; the round's own qr/till origin is `round_source`, the spelling
    -- pos_submit_order v2's envelope already uses.
    v_data := jsonb_strip_nulls(jsonb_build_object(
      'order_id',          NEW.order_id::text,
      'order_number',      v_reference,
      'round_id',          NEW.id::text,
      'round_number',      v_number,
      'round_total',       v_round_total,
      'round_source',      NULLIF(v_source, ''),
      'round_sent_at',     to_char(timezone('utc', COALESCE(NEW.sent_at, now())),
                                   'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
      'store_id',          NEW.store_id::text,
      'store_name',        NULLIF(v_store_name, ''),
      'order_type',        NULLIF(v_order_type, ''),
      'table_id',          CASE WHEN NEW.table_id IS NOT NULL
                                THEN NEW.table_id::text ELSE NULL END,
      'table_number',      v_table_no,
      'customer_name',     v_customer,
      'related_entity_id', NEW.order_id::text,
      'route_name',        '/ManageTables',
      'source',            'cafe_round_trigger',
      'created_by',        NULLIF(COALESCE(NULLIF(v_sender, ''), v_actor), ''),
      'created_at',        to_char(timezone('utc', now()),
                                   'YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ));

    INSERT INTO public.notifications (
      id, user_id, title, body, type, is_read, data, created_at
    )
    VALUES (
      gen_random_uuid(),
      v_owner,
      v_title,
      v_body,
      'cafeRoundSent',
      FALSE,
      v_data,
      timezone('utc', now())
    );

  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'notify_store_on_cafe_round: round % on order % not notified: % (%)',
      NEW.id,
      COALESCE(NEW.order_id::text, ''),
      SQLERRM,
      SQLSTATE;
  END;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.notify_store_on_cafe_round() IS
  'AFTER INSERT ON cafe_rounds (not cancelled): writes the store owner''s notification (type cafeRoundSent, NEW — parseType folds it to general until messaging adds it) with the round contract in data. Skips a null/non-uuid/unknown owner, a round the owner sent themselves, the owner''s own tab, a repeat of the same round inside 2 minutes, and round 1 of a tab whose own new-order notification was just written. Any error is a WARNING: it can never fail the round. 20260924_notify_store_on_new_order.sql';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.notify_store_on_cafe_round() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on notify_store_on_cafe_round; verify manually. Without owner postgres the definer insert is subject to notifications_own and every notification degrades to a warning.';
END $$;

REVOKE ALL ON FUNCTION public.notify_store_on_cafe_round() FROM PUBLIC;
DO $$
BEGIN
  EXECUTE 'REVOKE ALL ON FUNCTION public.notify_store_on_cafe_round() FROM anon, authenticated';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Roles anon/authenticated not present; skipped the REVOKE.';
END $$;


-- ── 5. The triggers ────────────────────────────────────────────────────────
-- AFTER, so an order that fails to insert notifies nobody; per row.
DROP TRIGGER IF EXISTS orders_notify_store_new_order ON public.orders;
CREATE TRIGGER orders_notify_store_new_order
  AFTER INSERT ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_store_on_new_order();

-- The round half, only where the table exists. Re-running this file after
-- 20260920_cafe_rounds.sql is what creates it.
DO $$
BEGIN
  IF to_regclass('public.cafe_rounds') IS NULL THEN
    RAISE NOTICE 'Skipped trigger cafe_rounds_notify_store_round: public.cafe_rounds does not exist. No round is notified until this file is re-run after 20260920_cafe_rounds.sql.';
    RETURN;
  END IF;

  EXECUTE 'DROP TRIGGER IF EXISTS cafe_rounds_notify_store_round ON public.cafe_rounds';
  -- WHEN: a round that arrives already cancelled was never sent to anyone.
  EXECUTE 'CREATE TRIGGER cafe_rounds_notify_store_round'
       || ' AFTER INSERT ON public.cafe_rounds'
       || ' FOR EACH ROW'
       || ' WHEN (NEW.cancelled_at IS NULL)'
       || ' EXECUTE FUNCTION public.notify_store_on_cafe_round()';
  RAISE NOTICE 'Created trigger cafe_rounds_notify_store_round on public.cafe_rounds.';
END $$;


-- ── 6. Closing assertion ───────────────────────────────────────────────────
DO $$
DECLARE
  v_name TEXT;
  v_count INTEGER;
  v_secdef BOOLEAN;
  v_owner TEXT;
  v_config TEXT[];
  v_enabled "char";
  v_type SMALLINT;
BEGIN
  FOREACH v_name IN ARRAY ARRAY['notify_store_on_new_order',
                                'notify_store_on_cafe_round']
  LOOP
    SELECT count(*) INTO v_count
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = v_name;
    IF v_count <> 1 THEN
      RAISE EXCEPTION 'Expected exactly one %, found %', v_name, v_count;
    END IF;

    SELECT p.prosecdef, pg_get_userbyid(p.proowner), p.proconfig
      INTO v_secdef, v_owner, v_config
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = v_name;

    IF NOT v_secdef THEN
      RAISE EXCEPTION '% is not SECURITY DEFINER', v_name;
    END IF;
    IF v_owner <> 'postgres' THEN
      RAISE NOTICE '% is owned by % (expected postgres): fix the owner or notifications degrade to warnings.', v_name, v_owner;
    END IF;
    IF v_config IS NULL
       OR NOT EXISTS (SELECT 1 FROM unnest(v_config) c WHERE c LIKE 'search\_path=%') THEN
      RAISE EXCEPTION '% has no pinned search_path', v_name;
    END IF;
  END LOOP;

  -- The order trigger: must exist.
  SELECT tgenabled, tgtype INTO v_enabled, v_type
  FROM pg_trigger
  WHERE tgrelid = 'public.orders'::regclass
    AND NOT tgisinternal
    AND tgname = 'orders_notify_store_new_order';
  IF v_enabled IS NULL THEN
    RAISE EXCEPTION 'Trigger orders_notify_store_new_order was not created';
  END IF;
  IF v_enabled <> 'O' THEN
    RAISE EXCEPTION 'Trigger orders_notify_store_new_order is not enabled (tgenabled %)', v_enabled;
  END IF;
  -- ROW (1) + INSERT (4) = 5; BEFORE would add 2, UPDATE 16, DELETE 8.
  IF v_type <> 5 THEN
    RAISE EXCEPTION 'Trigger orders_notify_store_new_order has tgtype % (expected 5 = AFTER INSERT FOR EACH ROW)', v_type;
  END IF;

  -- The round trigger: required only where the table exists.
  IF to_regclass('public.cafe_rounds') IS NULL THEN
    RAISE NOTICE 'public.cafe_rounds absent: cafe_rounds_notify_store_round is not asserted. Re-run this file after 20260920_cafe_rounds.sql.';
  ELSE
    SELECT tgenabled, tgtype INTO v_enabled, v_type
    FROM pg_trigger
    WHERE tgrelid = 'public.cafe_rounds'::regclass
      AND NOT tgisinternal
      AND tgname = 'cafe_rounds_notify_store_round';
    IF v_enabled IS NULL THEN
      RAISE EXCEPTION 'Trigger cafe_rounds_notify_store_round was not created although public.cafe_rounds exists';
    END IF;
    IF v_enabled <> 'O' THEN
      RAISE EXCEPTION 'Trigger cafe_rounds_notify_store_round is not enabled (tgenabled %)', v_enabled;
    END IF;
    IF v_type <> 5 THEN
      RAISE EXCEPTION 'Trigger cafe_rounds_notify_store_round has tgtype % (expected 5 = AFTER INSERT FOR EACH ROW)', v_type;
    END IF;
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
-- 1. Both functions: definer, owner, pinned search_path, no client EXECUTE:
--      SELECT p.oid::regprocedure AS fn, p.prosecdef, pg_get_userbyid(p.proowner) AS owner,
--             p.proconfig, p.proacl
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public'
--        AND p.proname IN ('notify_store_on_new_order', 'notify_store_on_cafe_round');
--    Expect two rows, prosecdef true, owner postgres,
--    proconfig {search_path=public, pg_temp}, and an ACL naming postgres only
--    (or NULL after the REVOKE of a default ACL).
--
-- 2. The triggers, beside every other trigger on their tables:
--      SELECT c.relname, t.tgname, t.tgenabled, t.tgtype, pg_get_triggerdef(t.oid)
--      FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
--      WHERE NOT t.tgisinternal
--        AND c.relname IN ('orders', 'cafe_rounds')
--      ORDER BY c.relname, t.tgname;
--    Expect orders_notify_store_new_order (tgenabled 'O', tgtype 5) and, once
--    20260920_cafe_rounds is applied and this file re-run,
--    cafe_rounds_notify_store_round (tgtype 5, definition carrying
--    WHEN (new.cancelled_at IS NULL)). No round trigger before that: that IS
--    the degradation, not a failure.
--
-- 3. The last ten store-side rows with their data (the contract, as stored):
--      SELECT n.id, n.user_id, n.type, n.title, n.body, n.is_read, n.created_at,
--             n.data
--      FROM public.notifications n
--      WHERE lower(btrim(COALESCE(n.type, ''))) IN ('neworder', 'ordercreated', 'caferoundsent')
--      ORDER BY n.created_at DESC
--      LIMIT 10;
--    A trigger row carries data.source = 'orders_insert_trigger' or
--    'cafe_round_trigger'; the client's row carries no `source` at all, and no
--    order_type / table_id / status.
--
-- 4. THE DOUBLE-SHOW PROBE. One order, two new-order rows for the same owner
--    inside two minutes = an app build in the field still calling
--    `_notifyStore` from checkout.dart:
--      SELECT n.user_id,
--             n.data->>'order_id' AS order_id,
--             count(*)                                                            AS total,
--             count(*) FILTER (WHERE n.data->>'source' = 'orders_insert_trigger')  AS from_trigger,
--             count(*) FILTER (WHERE n.data->>'source' IS NULL)                    AS from_client,
--             min(n.created_at) AS first_at,
--             max(n.created_at) AS last_at
--      FROM public.notifications n
--      WHERE lower(btrim(COALESCE(n.type, ''))) IN ('neworder', 'ordercreated')
--        AND n.created_at >= now() - INTERVAL '7 days'
--        AND n.data->>'order_id' IS NOT NULL
--      GROUP BY 1, 2
--      HAVING count(*) > 1
--      ORDER BY last_at DESC;
--    Expect 0 rows once the client write is retired. Before that, expect one
--    row per order placed by a shopper whose app still writes.
--
-- 5. THE COLLAPSE PROBE (needs 20260920_cafe_rounds). A café tab must have ONE
--    row for its opening, not two. Per tab: the new-order rows and the round
--    rows the owner actually received:
--      SELECT r.order_id,
--             min(r.round_number) AS first_round,
--             count(*)            AS rounds,
--             (SELECT count(*) FROM public.notifications n
--               WHERE n.data->>'order_id' = r.order_id::text
--                 AND lower(btrim(COALESCE(n.type, ''))) IN ('neworder', 'ordercreated')) AS order_rows,
--             (SELECT count(*) FROM public.notifications n
--               WHERE n.data->>'order_id' = r.order_id::text
--                 AND lower(btrim(COALESCE(n.type, ''))) = 'caferoundsent') AS round_rows
--      FROM public.cafe_rounds r
--      WHERE r.sent_at >= now() - INTERVAL '7 days'
--      GROUP BY r.order_id
--      ORDER BY 1;
--    Expect, for a tab opened after this file: order_rows = 1 and
--    round_rows = rounds − 1 (round 1 collapsed into the order's row). For a
--    tab that predates rounds: order_rows = 0 and round_rows = rounds.
--
-- 6. Recipients these triggers will SKIP, so the silence is explained before
--    it is reported as a bug (informational, no write):
--      WITH s AS MATERIALIZED (
--        SELECT id, lower(btrim(COALESCE(owner_id, ''))) AS uid FROM public.stores
--      ), valid AS MATERIALIZED (
--        SELECT id, uid::uuid AS owner FROM s
--        WHERE uid ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
--      )
--      SELECT (SELECT count(*) FROM s WHERE uid = '') AS no_owner,
--             (SELECT count(*) FROM s
--               WHERE uid <> ''
--                 AND uid !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') AS legacy_uid,
--             (SELECT count(*) FROM valid v
--               WHERE NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v.owner)) AS no_user_row,
--             (SELECT count(*) FROM public.orders o JOIN valid v ON v.id = o.store_id
--               WHERE lower(btrim(COALESCE(o.user_id, ''))) = v.owner::text) AS owner_own_orders;
--    The uuid cast lives in the SELECT list of a MATERIALIZED CTE whose WHERE
--    has already applied the regex, so a legacy non-uuid owner_id can never be
--    cast (the shape check 5 of the sibling file uses).
--
-- 7. RLS is on and not FORCED, so the definer inserts are not filtered:
--      SELECT relname, relrowsecurity, relforcerowsecurity
--      FROM pg_class WHERE oid = 'public.notifications'::regclass;
--    Expect (true, false). With relforcerowsecurity true, every notification
--    these triggers write becomes a warning instead.
--
-- 8. The index is there and is the one both probes use:
--      SELECT indexname, indexdef FROM pg_indexes
--      WHERE schemaname = 'public' AND tablename = 'notifications';
--    Expect idx_notifications_user_created on (user_id, created_at DESC).
--
-- 9. A dry run as a SHOPPER, rolled back (nothing lasts). Replace the three
--    placeholders and run the whole block at once:
--      BEGIN;
--      SELECT set_config('request.jwt.claims',
--                        json_build_object('sub', '<shopper uuid>', 'role', 'authenticated')::text, true);
--      INSERT INTO public.orders (user_id, store_id, order_number, status, total_price, items, order_type)
--      VALUES ('<shopper uuid>', '<store uuid>', 'TEST-1', 'pending', 120,
--              '[{"product_id":"00000000-0000-0000-0000-000000000001","quantity":3}]'::jsonb,
--              'delivery');
--      SELECT type, title, body, data FROM public.notifications
--      WHERE data->>'order_number' = 'TEST-1' ORDER BY created_at DESC LIMIT 1;
--      ROLLBACK;
--    Expect one row, type newOrder, user_id = the store's owner,
--    data.item_count = 3, data.total_amount = 120.00,
--    data.source = 'orders_insert_trigger', data.created_by = the shopper.
--    No customer_name: a delivery row carries none (see the contract).
--
-- 10. The own-shop skip, rolled back. The same block with the STORE OWNER's
--     uuid as both 'sub' and user_id:
--     Expect NO new notification row.
--     Run it once more with 'sub' = the owner and user_id = a shopper: still
--     no row (the owner wrote it themselves, at the till).
--
-- 11. The dedupe, rolled back. Insert a client-shaped row first, then the
--     order:
--      BEGIN;
--      INSERT INTO public.notifications (user_id, title, body, type, data)
--      VALUES ('<owner uuid>'::uuid, 'New order TEST-2', 'A customer placed an order.',
--              'newOrder', jsonb_build_object('order_id', '<the order uuid you will insert>'));
--      INSERT INTO public.orders (id, user_id, store_id, order_number, status, total_price, items)
--      VALUES ('<the same order uuid>', '<shopper uuid>', '<store uuid>', 'TEST-2', 'pending', 50, '[]'::jsonb);
--      SELECT count(*) FROM public.notifications WHERE data->>'order_id' = '<the same order uuid>';
--      ROLLBACK;
--     Expect 1, not 2.
--
-- 12. The round collapse, rolled back (needs 20260920_cafe_rounds):
--      BEGIN;
--      SELECT set_config('request.jwt.claims',
--                        json_build_object('sub', '<guest uuid>', 'role', 'authenticated')::text, true);
--      SELECT public.pos_submit_order('<store uuid>'::uuid, '<table uuid>'::uuid,
--             '[{"product_id":"<product uuid>","quantity":1}]'::jsonb,
--             NULL, 'Test guest', NULL, NULL, '<table qr token>');
--      SELECT type, title, data->>'round_number' AS round_number, data->>'source' AS source
--      FROM public.notifications WHERE user_id = '<owner uuid>'::uuid
--      ORDER BY created_at DESC LIMIT 5;
--      ROLLBACK;
--     Expect exactly ONE row for the opening send: type newOrder,
--     source 'orders_insert_trigger'. Repeat the pos_submit_order call with
--     the returned order id to send round 2 and expect a SECOND row, type
--     cafeRoundSent, data.round_number 2, data.round_source 'qr'.
--
-- SIGNED-IN TESTS (writes; not read-only):
--   a. Place a delivery order as a shopper. The owner's inbox shows ONE row
--      (two until `_notifyStore` is retired — check 4 finds them).
--   b. Place an order, then kill the app the instant the confirmation dialog
--      appears. The owner is still told: that is hole 1 closed.
--   c. Order from your OWN shop as its owner: no notification to yourself.
--   d. Scan a table QR as a guest and send a first round. The owner gets one
--      row, not two, and its tap opens the order.
--   e. Send a second round at the same table. The owner gets a cafeRoundSent
--      row; its tap opens /ManageTables. Until messaging adds the type it
--      reads as a `general` row with the English stored copy, is filtered by
--      "general notifications", and carries the bell glyph.
--   f. Send a round from the till as the owner: no notification (own action).
--   g. A store whose owner_id is a legacy Firebase uid: the order still saves
--      and the postgres log carries one WARNING.
-- ============================================================
