-- ============================================================
-- PROTECT public.marketplace_idempotency_keys
-- ============================================================
-- Created at 20260318_marketplace_reliability.sql:3-12 and never given row
-- level security. It stores the full JSONB response of every cart add, chat
-- open/send and checkout (order ids, totals, conversation rows) under a
-- client-chosen key. With Supabase's default grants to `anon` and
-- `authenticated`, any caller could read every stored response and insert
-- rows that a later RPC call would replay as its own result.
--
-- ── Who reads and writes it (all SECURITY DEFINER) ──────────────────────────
--
--   marketplace_add_to_cart            20260318_marketplace_reliability.sql:232 (DEFINER :240)
--   marketplace_get_or_create_chat     20260319_favorites_and_chat_hardening.sql:18 (DEFINER :25)
--   marketplace_send_message           20260318_marketplace_reliability.sql:558 (DEFINER :568)
--   marketplace_checkout               20260912_add_order_delivery_fee.sql:113 (DEFINER :125)
--   marketplace_checkout_single_product 20260912_add_order_delivery_fee.sql:506 (DEFINER :520)
--   trigger set_marketplace_idempotency_updated_at -> set_row_updated_at()
--     (fires inside those DEFINER calls)
--
-- No Dart file touches the table directly (grep of lib/ finds nothing). The
-- messaging fallbacks (message_repository.dart) dedupe on
-- messages.idempotency_key instead and never read this table.
--
-- ── What this does ──────────────────────────────────────────────────────────
--
--   1. Asserts no invoker-rights function references the table, and that
--      every referencing function is owned by the table's owner or by a role
--      that bypasses RLS. Either failure aborts before anything changes.
--   2. ENABLE ROW LEVEL SECURITY with NO policy: default deny for clients.
--   3. REVOKE ALL from anon and authenticated, so the table is closed even if
--      RLS were ever disabled by mistake.
--
-- The DEFINER functions run as their owner (postgres, the table owner), and
-- a table owner is not subject to its own RLS unless FORCE is set (it is not),
-- so every RPC keeps working unchanged.
--
-- Idempotent: ENABLE and REVOKE are no-ops when already applied.
-- ============================================================

DO $$
DECLARE
  v_table_owner OID;
  v_invoker TEXT;
  v_foreign_owner TEXT;
BEGIN
  SELECT c.relowner
    INTO v_table_owner
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'marketplace_idempotency_keys';

  IF v_table_owner IS NULL THEN
    RAISE NOTICE 'marketplace_idempotency_keys does not exist; nothing to protect.';
    RETURN;
  END IF;

  SELECT string_agg(p.oid::regprocedure::text, ', ')
    INTO v_invoker
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND NOT p.prosecdef
    AND p.prosrc ILIKE '%marketplace_idempotency_keys%';

  IF v_invoker IS NOT NULL THEN
    RAISE EXCEPTION 'protect_idempotency_keys aborted: SECURITY INVOKER function(s) use the table: %', v_invoker;
  END IF;

  SELECT string_agg(p.oid::regprocedure::text || ' owned by ' || r.rolname, ', ')
    INTO v_foreign_owner
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  JOIN pg_roles r ON r.oid = p.proowner
  WHERE n.nspname = 'public'
    AND p.prosrc ILIKE '%marketplace_idempotency_keys%'
    AND p.proowner <> v_table_owner
    AND NOT r.rolsuper
    AND NOT r.rolbypassrls;

  IF v_foreign_owner IS NOT NULL THEN
    RAISE EXCEPTION 'protect_idempotency_keys aborted: function owner is not the table owner and does not bypass RLS, so it would be denied: %', v_foreign_owner;
  END IF;
END $$;

ALTER TABLE public.marketplace_idempotency_keys ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.marketplace_idempotency_keys FROM anon, authenticated;

NOTIFY pgrst, 'reload schema';
