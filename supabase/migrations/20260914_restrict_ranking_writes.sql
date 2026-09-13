-- ============================================================
-- RESTRICT RANKING WRITES: no client may write public.top_ranks
-- ============================================================
-- `top_ranks_write_auth` (created under the same name twice:
-- 20260317_enable_realtime_and_rankings.sql:57-60 and
-- 20260317_fix_top_ranks_and_rls.sql:33-36) allows INSERT/UPDATE/DELETE on
-- every ranking row to ANY signed-in account. A merchant could PATCH their
-- own `ranking_score` or `rank` over PostgREST; the cron job repaired it
-- within 15 minutes, but the board showed the forged value until then and
-- realtime pushed it to every open client.
--
-- ── Who writes top_ranks after this migration ──────────────────────────────
--
--   * public.refresh_top_ranks()  (20260912_refresh_top_ranks.sql:60-63)
--     SECURITY DEFINER, OWNER postgres, run by pg_cron every 15 minutes.
--     pg_cron carries no JWT, so `auth.role()` is NULL there and the policy
--     dropped below NEVER admitted the cron path: the job already writes
--     through its owner's rights. Dropping the policy cannot stop it.
--   * Nothing else. capture_monthly_ranking_snapshot() and
--     get_monthly_movers() only READ top_ranks (and are DEFINER anyway).
--
-- ── Client writers that will now be refused (42501) ────────────────────────
--
--   * lib/services/supabase/realtime/supabase_top_ranks_writer.dart
--     :138 upsert, :207 update. Dev-only, gated by
--     AppConfig.enableTopRanksWriter. It already detects 42501 and disables
--     itself (:226-247), so no crash; ranking can retire it.
--
-- Reads are unchanged: `top_ranks_read_all` (SELECT true) stays, so
-- ranking_repository.dart, discover_providers.dart:46 and feed_providers.dart
-- keep working, including their realtime streams.
--
-- Idempotent: DROP POLICY IF EXISTS; the assertion block only reads catalogs.
-- ============================================================

-- ── 1. Assert every server-side writer is SECURITY DEFINER ──────────────────
-- Aborts the migration (nothing below runs) if any function in `public`
-- writes top_ranks with invoker rights, because that function would start
-- failing the moment the policy goes.
DO $$
DECLARE
  v_bad TEXT;
BEGIN
  SELECT string_agg(p.oid::regprocedure::text, ', ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND NOT p.prosecdef
    AND p.prosrc ~* '(insert\s+into|update|delete\s+from)\s+(public\.)?top_ranks\M';

  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'restrict_ranking_writes aborted: SECURITY INVOKER function(s) write top_ranks: %', v_bad;
  END IF;
END $$;

-- ── 2. Drop the client write policy ─────────────────────────────────────────
DROP POLICY IF EXISTS "top_ranks_write_auth" ON public.top_ranks;

-- Keep (restate) the public read policy so this file alone describes the
-- table's complete access rule.
DROP POLICY IF EXISTS "top_ranks_read_all" ON public.top_ranks;
CREATE POLICY "top_ranks_read_all" ON public.top_ranks FOR SELECT USING (true);

ALTER TABLE public.top_ranks ENABLE ROW LEVEL SECURITY;

NOTIFY pgrst, 'reload schema';
