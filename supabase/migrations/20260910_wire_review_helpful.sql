-- ============================================================
-- HELPFUL REACTIONS: wire them to the ranking they are said to move
-- ============================================================
-- Screen 2c labels the Helpful button with what it does to the store's rank
-- ("Helpful votes lift this store's rank, up to +0.30"). That sentence was
-- false, and this migration is what makes it true.
--
-- The ranking's helpfulness term is
--   helpfulnessBoost = min(0.3, helpfulCount / max(1, reviewCount))
-- (`RealtimeRankingService.calculateRankingScore`). Every writer sources
-- `helpfulCount` from the `reviews.likes_count` column:
--
--   * lib/services/supabase/realtime/supabase_top_ranks_writer.dart  (likes_count)
--   * lib/providers/realtime_ranking_providers.dart                  (likes_count)
--   * lib/services/top_ranks_writer.dart -> top_stores_repository.dart
--
-- But `likes_count` was declared `INTEGER DEFAULT 0` in the initial schema and
-- nothing ever wrote to it. Helpful reactions land in `review_reactions`;
-- thumb-ups landed in `review_likes`. Neither was connected to the column, so
-- `helpfulnessBoost` evaluated to min(0.3, 0/n) = 0 for every store in the
-- product, always. The term existed in the formula and in the copy, and
-- nowhere else.
--
-- Derived by trigger rather than by application code, for the reason
-- `20260907_wire_post_likes.sql` gives about `posts.likes_count`: a count
-- maintained by read-modify-write drifts, and this one feeds a public ranking.
--
-- `review_likes` is deliberately NOT summed in. It is written only by the
-- legacy thumb-up in `review_item.dart`, which screen 2c replaces with the
-- reaction control — a second, uncounted "like" on the same review would
-- double-count the same intent. The table is left in place rather than
-- dropped; nothing reads it now.
-- ============================================================

-- ── 1. Lookup path for the count ────────────────────────────────────────────
-- The primary key is (review_id, user_id), so review_id is already a usable
-- prefix; this partial index narrows the scan to the reaction type that counts.

CREATE INDEX IF NOT EXISTS review_reactions_helpful_idx
  ON public.review_reactions (review_id)
  WHERE reaction_type = 'helpful';

-- ── 2. Keep reviews.likes_count derived ─────────────────────────────────────

CREATE OR REPLACE FUNCTION public.sync_review_helpful_count()
RETURNS TRIGGER
LANGUAGE plpgsql
-- SECURITY DEFINER: the user marking a review helpful is not its author, and
-- RLS on `reviews` restricts writes to the author. Without this the UPDATE is
-- silently filtered out and the count never moves — the same failure the post
-- likes trigger documents.
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_old_review_id UUID;
  v_new_review_id UUID;
BEGIN
  -- NEW is unassigned on DELETE and OLD is unassigned on INSERT, so branch on
  -- TG_OP rather than reaching for whichever happens to be populated.
  IF TG_OP <> 'INSERT' THEN
    v_old_review_id := OLD.review_id;
  END IF;
  IF TG_OP <> 'DELETE' THEN
    v_new_review_id := NEW.review_id;
  END IF;

  -- UPDATE matters here and not only INSERT/DELETE: the client upserts on
  -- (review_id, user_id), so switching a reaction from 'love' to 'helpful'
  -- arrives as an UPDATE of reaction_type on an existing row. A trigger that
  -- only watched INSERT and DELETE would miss every reaction *change*.
  IF v_new_review_id IS NOT NULL THEN
    UPDATE public.reviews r
    SET likes_count = (
          SELECT COUNT(*)
          FROM public.review_reactions x
          WHERE x.review_id = v_new_review_id
            AND x.reaction_type = 'helpful'
        )
    WHERE r.id = v_new_review_id;
  END IF;

  IF v_old_review_id IS NOT NULL AND v_old_review_id IS DISTINCT FROM v_new_review_id THEN
    UPDATE public.reviews r
    SET likes_count = (
          SELECT COUNT(*)
          FROM public.review_reactions x
          WHERE x.review_id = v_old_review_id
            AND x.reaction_type = 'helpful'
        )
    WHERE r.id = v_old_review_id;
  END IF;

  RETURN NULL;
END;
$$;

-- SECURITY DEFINER runs as the function's owner, so that owner must hold rights
-- over `reviews`. Stated explicitly rather than depending on whichever role
-- happened to apply this migration.
DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.sync_review_helpful_count() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on sync_review_helpful_count; verify manually.';
END $$;

DROP TRIGGER IF EXISTS review_reactions_sync_helpful ON public.review_reactions;
CREATE TRIGGER review_reactions_sync_helpful
  AFTER INSERT OR UPDATE OR DELETE ON public.review_reactions
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_review_helpful_count();

-- ── 3. Backfill ─────────────────────────────────────────────────────────────
-- Without this, every reaction cast before today stays uncounted and the
-- ranking keeps ignoring signal it already holds.

UPDATE public.reviews r
SET likes_count = COALESCE((
      SELECT COUNT(*)
      FROM public.review_reactions x
      WHERE x.review_id = r.id
        AND x.reaction_type = 'helpful'
    ), 0);
