-- ============================================================
-- POST-MIGRATION VERIFICATION  (2026-09-07 migrations)
-- ============================================================
-- Run this once in the Supabase SQL Editor after applying:
--   20260907_add_monthly_movers.sql
--   20260907_wire_post_likes.sql
--   20260907_improve_reviews.sql
--
-- Returns one row per check. Every `status` should read OK.
--
-- Structural checks are read-only. Two checks *execute* the new functions,
-- which is the point: the failure modes that matter here (RETURNS TABLE
-- ambiguity, result-type mismatch) raise at call time, not at CREATE time, so
-- a migration that applied cleanly can still be broken.
--
-- NOTE: `capture_monthly_ranking_snapshot()` writes. That is intended and
-- idempotent — it inserts at most one snapshot per category per calendar month
-- and the app calls it on its own. Running it here is safe.
-- ============================================================

WITH checks AS (

  -- ── Structure ──────────────────────────────────────────────────────────
  SELECT 1 AS ord, 'table: ranking_snapshots' AS check_name,
         CASE WHEN to_regclass('public.ranking_snapshots') IS NOT NULL
              THEN 'OK' ELSE 'MISSING' END AS status

  UNION ALL SELECT 2, 'column: reviews.title',
         CASE WHEN EXISTS (SELECT 1 FROM information_schema.columns
                           WHERE table_schema='public' AND table_name='reviews'
                             AND column_name='title')
              THEN 'OK' ELSE 'MISSING' END

  UNION ALL SELECT 3, 'column: reviews.is_verified',
         CASE WHEN EXISTS (SELECT 1 FROM information_schema.columns
                           WHERE table_schema='public' AND table_name='reviews'
                             AND column_name='is_verified')
              THEN 'OK' ELSE 'MISSING' END

  -- ── Uniqueness (the integrity fixes) ───────────────────────────────────
  UNION ALL SELECT 4, 'index: reviews_user_store_uniq',
         CASE WHEN EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public'
                           AND indexname='reviews_user_store_uniq')
              THEN 'OK' ELSE 'MISSING' END

  UNION ALL SELECT 5, 'index: likes_user_post_uniq',
         CASE WHEN EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public'
                           AND indexname='likes_user_post_uniq')
              THEN 'OK' ELSE 'MISSING' END

  UNION ALL SELECT 6, 'index: likes_user_review_uniq',
         CASE WHEN EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public'
                           AND indexname='likes_user_review_uniq')
              THEN 'OK' ELSE 'MISSING' END

  -- ── Triggers ───────────────────────────────────────────────────────────
  UNION ALL SELECT 7, 'trigger: likes_sync_post_count',
         CASE WHEN EXISTS (SELECT 1 FROM pg_trigger
                           WHERE tgname='likes_sync_post_count' AND NOT tgisinternal)
              THEN 'OK' ELSE 'MISSING' END

  UNION ALL SELECT 8, 'trigger: reviews_set_verified',
         CASE WHEN EXISTS (SELECT 1 FROM pg_trigger
                           WHERE tgname='reviews_set_verified' AND NOT tgisinternal)
              THEN 'OK' ELSE 'MISSING' END

  UNION ALL SELECT 9, 'trigger: reviews_reject_self',
         CASE WHEN EXISTS (SELECT 1 FROM pg_trigger
                           WHERE tgname='reviews_reject_self' AND NOT tgisinternal)
              THEN 'OK' ELSE 'MISSING' END

  -- ── Ownership of the SECURITY DEFINER likes trigger ────────────────────
  -- If this is not a superuser-ish role, the trigger's UPDATE on `posts` gets
  -- filtered by RLS and like counts silently never move.
  UNION ALL SELECT 10, 'owner: sync_post_likes_count',
         COALESCE((SELECT 'owner=' || pg_get_userbyid(p.proowner)
                   FROM pg_proc p
                   JOIN pg_namespace n ON n.oid = p.pronamespace
                   WHERE n.nspname='public' AND p.proname='sync_post_likes_count'),
                  'MISSING')

  -- ── Execution: these prove the functions actually run ──────────────────
  UNION ALL SELECT 11, 'exec: capture_monthly_ranking_snapshot()',
         'OK rows_written=' || public.capture_monthly_ranking_snapshot()::text

  UNION ALL SELECT 12, 'exec: get_monthly_movers(''All'')',
         'OK rows=' || (SELECT count(*)::text FROM public.get_monthly_movers('All'))

  -- ── Data sanity ────────────────────────────────────────────────────────
  -- Expect 0. Anything above 0 means the dedupe did not take.
  UNION ALL SELECT 13, 'duplicate store reviews remaining',
         (SELECT COALESCE(count(*),0)::text FROM (
            SELECT user_id, store_id FROM public.reviews
            WHERE product_id IS NULL AND store_id IS NOT NULL
            GROUP BY user_id, store_id HAVING count(*) > 1) d)

  UNION ALL SELECT 14, 'reviews flagged verified',
         (SELECT count(*)::text FROM public.reviews WHERE is_verified)

  UNION ALL SELECT 15, 'snapshots recorded',
         (SELECT count(*)::text FROM public.ranking_snapshots)
)
SELECT check_name, status FROM checks ORDER BY ord;
