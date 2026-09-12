-- ============================================================
-- ORDER STATUS: give the delivery tracker somewhere to go
-- ============================================================
-- `orders.status` has always allowed
--   pending | confirmed | preparing | out_for_delivery | delivered | cancelled
-- (20260314_init_schema.sql:177), and `marketplace_checkout` sets 'confirmed'
-- the moment an order is written. After that, NOTHING in the marketplace ever
-- writes the column again. Every shopper's delivery tracker on screen 2f is
-- therefore frozen at stage two forever, and the store has no way to say the
-- food left the kitchen.
--
-- This adds the one missing verb: `marketplace_set_order_status`.
--
-- ── Who may move what ───────────────────────────────────────────────────────
--
-- Forward along the ladder: the owner of the order's store, only. The store is
-- the only party that knows whether the order is being prepared or is on its
-- way; letting the shopper self-report would make the tracker fiction.
--
-- Cancel: the shopper OR the store owner, and only while the order is still at
-- pending / confirmed / preparing — that is, before it has been handed to a
-- courier. Once `out_for_delivery` is set, somebody is physically carrying the
-- goods to an address and "cancelled" would be a lie about where they are; at
-- that point the order can only end as `delivered`. Cancelling at `preparing`
-- is allowed rather than cut off at `confirmed` because this is a
-- cash-on-delivery marketplace where the shopper can still reach the store by
-- phone, and an order the shopper no longer wants is better cancelled than
-- delivered and refused at the door.
--
-- ── Forward-only, but not single-step ───────────────────────────────────────
--
-- A store that forgets to tap "preparing" and taps "out for delivery" is
-- telling the truth about a real order; refusing that would leave the order
-- stuck and teach the store to distrust the buttons. So any strictly-forward
-- move is allowed and only backward moves are refused. Re-sending the status
-- an order already has is a no-op success, so the app's retry queue
-- (`retry_queue_service.dart`) can replay a call safely.
--
-- ── Shape ───────────────────────────────────────────────────────────────────
--
-- Returns the same JSONB envelope as every other marketplace RPC
-- ({success, status, data, warnings, error{code,message,action}}), so
-- `MarketplaceOperationResult.fromMap` reads it with no new decoder.
--
-- ── What this does NOT do ───────────────────────────────────────────────────
--
-- It does not lock the column. `orders_user_access` (init schema:523) is
-- `FOR ALL USING (...)` with no WITH CHECK, so for UPDATE the USING expression
-- is reused as the check and a shopper can still PATCH their own order's
-- status to anything at all, straight through PostgREST. This function is the
-- sanctioned path, not a gate. Tightening that policy is a separate change
-- with its own blast radius and is deliberately not bundled here.
-- ============================================================

-- ── 1. The ladder, as data ──────────────────────────────────────────────────
-- NULL for anything not on the ladder, including 'cancelled', which is a
-- terminal side-exit rather than a rung.

CREATE OR REPLACE FUNCTION public.order_status_rank(p_status TEXT)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE lower(btrim(COALESCE(p_status, '')))
    WHEN 'pending'          THEN 0
    WHEN 'confirmed'        THEN 1
    WHEN 'preparing'        THEN 2
    WHEN 'out_for_delivery' THEN 3
    WHEN 'delivered'        THEN 4
    ELSE NULL
  END;
$$;

GRANT EXECUTE ON FUNCTION public.order_status_rank(TEXT) TO authenticated;

-- ── 2. The transition ───────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.marketplace_set_order_status(
  p_order_id UUID,
  p_status TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order          public.orders%ROWTYPE;
  v_target         TEXT := lower(btrim(COALESCE(p_status, '')));
  v_current        TEXT;
  v_from_rank      INTEGER;
  v_to_rank        INTEGER;
  v_is_store_owner BOOLEAN := FALSE;
  v_is_shopper     BOOLEAN := FALSE;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before retrying.'
      )
    );
  END IF;

  v_to_rank := public.order_status_rank(v_target);

  IF v_to_rank IS NULL AND v_target <> 'cancelled' THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_status',
        'message', 'That is not a status an order can be in.',
        'action', 'Use pending, confirmed, preparing, out_for_delivery, delivered or cancelled.'
      )
    );
  END IF;

  SELECT *
    INTO v_order
  FROM public.orders
  WHERE id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This order no longer exists.',
        'action', 'Refresh the orders list.'
      )
    );
  END IF;

  v_current := lower(btrim(COALESCE(v_order.status, 'pending')));
  v_from_rank := public.order_status_rank(v_current);

  -- `stores.owner_id` and `orders.user_id` are both TEXT (they may hold a
  -- legacy Firebase UID), `auth.uid()` is UUID. Cast the uid, matching every
  -- shipped policy.
  v_is_shopper := (v_order.user_id = auth.uid()::text);
  v_is_store_owner := EXISTS (
    SELECT 1
    FROM public.stores s
    WHERE s.id = v_order.store_id
      AND s.owner_id = auth.uid()::text
  );

  IF NOT v_is_shopper AND NOT v_is_store_owner THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'This order is not yours to change.',
        'action', 'Open an order from your own list.'
      )
    );
  END IF;

  -- Idempotent replay: the retry queue may send the same call twice.
  IF v_current = v_target THEN
    RETURN jsonb_build_object(
      'success', true,
      'status', 'success',
      'warnings', jsonb_build_array('The order was already in that state.'),
      'error', NULL,
      'data', jsonb_build_object(
        'id', v_order.id,
        'order_number', v_order.order_number,
        'store_id', v_order.store_id,
        'status', v_order.status,
        'previous_status', v_order.status,
        'updated_at', v_order.updated_at
      )
    );
  END IF;

  -- Terminal states. A cancelled order is finished; so is a delivered one.
  IF v_current = 'cancelled' OR v_current = 'delivered' THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_finalized',
        'message', 'This order is already closed.',
        'action', 'A closed order cannot change state again.'
      )
    );
  END IF;

  IF v_target = 'cancelled' THEN
    -- Before hand-off to a courier only. See the header.
    IF v_from_rank IS NULL OR v_from_rank > 2 THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'error',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'order_already_shipped',
          'message', 'This order has already left for delivery.',
          'action', 'Contact the store to arrange a return instead.'
        )
      );
    END IF;
  ELSE
    -- Forward along the ladder: the store only.
    IF NOT v_is_store_owner THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'error',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'store_only',
          'message', 'Only the store can move an order along.',
          'action', 'Wait for the store to update the order, or cancel it.'
        )
      );
    END IF;

    IF v_from_rank IS NULL OR v_to_rank <= v_from_rank THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'error',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_transition',
          'message', 'An order cannot move backwards.',
          'action', 'Refresh the order and pick the next stage.'
        )
      );
    END IF;
  END IF;

  -- `updated_at` is maintained by the existing `set_orders_updated_at` trigger
  -- (20260318_marketplace_reliability.sql:178), so it is not set here; a second
  -- trigger or a manual assignment would be overwritten by it anyway.
  UPDATE public.orders
  SET
    status = v_target,
    confirmed_at = CASE
      WHEN v_target = 'confirmed' THEN COALESCE(confirmed_at, timezone('utc', now()))
      ELSE confirmed_at
    END
  WHERE id = p_order_id
  RETURNING *
    INTO v_order;

  RETURN jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', '[]'::jsonb,
    'error', NULL,
    'data', jsonb_build_object(
      'id', v_order.id,
      'order_number', v_order.order_number,
      'store_id', v_order.store_id,
      'status', v_order.status,
      'previous_status', v_current,
      'updated_at', v_order.updated_at
    )
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_status_internal_failure',
        'message', 'The order status could not be changed.',
        'action', 'Refresh the order and try again.'
      )
    );
END;
$$;

-- SECURITY DEFINER runs as the function's owner, so that owner must hold
-- rights over `orders`. Stated explicitly rather than depending on whichever
-- role happened to apply this migration — same pattern as
-- 20260910_wire_review_helpful.sql.
DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.marketplace_set_order_status(UUID, TEXT) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on marketplace_set_order_status; verify manually.';
END $$;

GRANT EXECUTE ON FUNCTION public.marketplace_set_order_status(UUID, TEXT) TO authenticated;

NOTIFY pgrst, 'reload schema';
