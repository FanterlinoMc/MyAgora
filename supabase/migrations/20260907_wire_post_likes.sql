-- ============================================================
-- POST LIKES: integrity + denormalised count
-- ============================================================
-- The `likes` table and `LikeRepository` already existed but were never wired
-- to the feed UI. Two schema problems had to be fixed before a like count
-- could be trusted:
--
-- 1. `UNIQUE(user_id, post_id, review_id, type)` does NOT prevent duplicate
--    post likes. For a post like `review_id` is NULL, and NULLs compare as
--    distinct in Postgres, so one user could insert unlimited rows for the same
--    post. `LikeRepository.likePost` guarded this with a read-then-insert,
--    which is racy — a double-tap on a slow connection is exactly the input
--    that produces duplicates. Fixed below with partial unique indexes.
--
-- 2. `posts.likes_count` was maintained by application code
--    (`ShoppingFeedRepository.likePost`) that incremented on read-modify-write,
--    never decremented, and was completely disconnected from the `likes` table.
--    It is now derived by trigger, and that application method has been
--    deleted.
-- ============================================================

-- ── 1. Remove pre-existing duplicates ───────────────────────────────────────
-- CREATE UNIQUE INDEX fails outright if duplicates exist, which would abort
-- this whole migration on an established database. This runs unconditionally
-- because we have no way to inspect the deployed data first; on a clean
-- database it is a harmless no-op.

DELETE FROM public.likes a
USING (
  SELECT id,
         ROW_NUMBER() OVER (
           PARTITION BY user_id, post_id
           ORDER BY created_at ASC, id ASC
         ) AS rn
  FROM public.likes
  WHERE type = 'post' AND post_id IS NOT NULL
) dupes
WHERE a.id = dupes.id AND dupes.rn > 1;

DELETE FROM public.likes a
USING (
  SELECT id,
         ROW_NUMBER() OVER (
           PARTITION BY user_id, review_id
           ORDER BY created_at ASC, id ASC
         ) AS rn
  FROM public.likes
  WHERE type = 'review' AND review_id IS NOT NULL
) dupes
WHERE a.id = dupes.id AND dupes.rn > 1;

-- ── 2. Real uniqueness ───────────────────────────────────────────────────────
-- Partial indexes, so each row type is constrained on the column that is
-- actually populated for it and the NULL-distinctness problem cannot apply.

CREATE UNIQUE INDEX IF NOT EXISTS likes_user_post_uniq
  ON public.likes (user_id, post_id) WHERE type = 'post';

CREATE UNIQUE INDEX IF NOT EXISTS likes_user_review_uniq
  ON public.likes (user_id, review_id) WHERE type = 'review';

-- Lookup path for "did this user like this post" and per-post counts.
CREATE INDEX IF NOT EXISTS likes_post_idx
  ON public.likes (post_id) WHERE type = 'post';

-- ── 3. Keep posts.likes_count derived ────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.sync_post_likes_count()
RETURNS TRIGGER
LANGUAGE plpgsql
-- SECURITY DEFINER: the user liking a post is almost never its author, and RLS
-- on `posts` restricts writes to the owner. Without this the UPDATE below is
-- silently filtered out and the count never moves.
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_post_id UUID;
BEGIN
  -- NEW is unassigned on DELETE and OLD is unassigned on INSERT; referencing
  -- the wrong one raises at runtime, so branch on TG_OP rather than COALESCE.
  IF TG_OP = 'DELETE' THEN
    v_post_id := OLD.post_id;
  ELSE
    v_post_id := NEW.post_id;
  END IF;

  IF v_post_id IS NULL THEN
    RETURN NULL;
  END IF;

  -- Recomputed rather than incremented: an absolute count cannot drift out of
  -- step with the rows it describes, whatever happens upstream.
  UPDATE public.posts p
  SET likes_count = (
        SELECT COUNT(*)
        FROM public.likes l
        WHERE l.post_id = v_post_id AND l.type = 'post'
      )
  WHERE p.id = v_post_id;

  RETURN NULL;
END;
$$;

-- SECURITY DEFINER runs as the function's owner, so that owner must have rights
-- over `posts`. Stated explicitly rather than depending on whichever role
-- happened to run this migration.
DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.sync_post_likes_count() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on sync_post_likes_count; verify manually.';
END $$;

DROP TRIGGER IF EXISTS likes_sync_post_count ON public.likes;
CREATE TRIGGER likes_sync_post_count
  AFTER INSERT OR DELETE ON public.likes
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_post_likes_count();

-- ── 4. Backfill ──────────────────────────────────────────────────────────────
-- Without this every existing post reads 0 until someone likes it again.

UPDATE public.posts p
SET likes_count = COALESCE((
      SELECT COUNT(*)
      FROM public.likes l
      WHERE l.post_id = p.id AND l.type = 'post'
    ), 0);
