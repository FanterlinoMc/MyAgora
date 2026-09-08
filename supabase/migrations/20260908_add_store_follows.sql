-- ============================================================
-- STORE FOLLOWS
-- ============================================================
-- The redesign's feed (spec screen 2a) has a "Following" tab with a count.
-- Nothing backed it: `FirestoreService.toggleStore` was a no-op that only
-- `debugPrint`ed, there was no follow control anywhere in the UI, and
-- `ShoppingFeedRepository.getFeedPosts` returned one global, unfiltered feed.
--
-- Design notes:
--
-- 1. Follow is NOT favourite. `public.favorites` already exists and is real,
--    but it means "save this store to come back to" — a private bookmark. It
--    is surfaced in the favourites page and drives no feed. Following is a
--    subscription to a store's posts. Overloading `favorites` would make the
--    Following tab silently change what the favourites page means, and would
--    make it impossible to ever show a public follower count. Separate table.
--
-- 2. `user_id` is UUID referencing `public.users(id)`, matching
--    `public.favorites` and `public.likes`. `auth.uid()` compares to it
--    directly with no cast — the `::text` casts elsewhere in this schema exist
--    only for tables whose `user_id` is TEXT (`orders`), and using one here
--    would be a type error.
--
-- 3. Rows are world-readable so a store can be shown a follower count, while
--    INSERT and DELETE are scoped to `auth.uid() = user_id`. There is
--    deliberately no UPDATE policy: a follow row has no mutable state, so the
--    only legitimate transitions are create and destroy.
-- ============================================================

-- ── 1. Table ─────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.store_follows (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, store_id)
);

-- ── 2. Indexes ───────────────────────────────────────────────────────────────
-- `(user_id)` serves the hydrate query the client runs once per session
-- ("which stores does this user follow"), which is also what the Following
-- feed filter and its count are built from.
--
-- The UNIQUE constraint above already creates a `(user_id, store_id)` index,
-- which Postgres can use for a `user_id`-only lookup as a leading-column
-- prefix — so no separate `(user_id)` index is created here. `(store_id)`
-- has no such prefix and does need its own.

CREATE INDEX IF NOT EXISTS store_follows_store_idx
  ON public.store_follows (store_id);

-- ── 3. RLS ───────────────────────────────────────────────────────────────────

ALTER TABLE public.store_follows ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "store_follows_read_all" ON public.store_follows;
CREATE POLICY "store_follows_read_all"
  ON public.store_follows FOR SELECT USING (true);

DROP POLICY IF EXISTS "store_follows_insert_own" ON public.store_follows;
CREATE POLICY "store_follows_insert_own"
  ON public.store_follows FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "store_follows_delete_own" ON public.store_follows;
CREATE POLICY "store_follows_delete_own"
  ON public.store_follows FOR DELETE
  USING (auth.uid() = user_id);

-- ── 4. Realtime ──────────────────────────────────────────────────────────────
-- `FollowRepository.observeFollows` subscribes with
-- `.from('store_follows').stream(...)`, the same mechanism
-- `FavoriteRepository.observeFavorites` uses. Without publication membership
-- that stream delivers the initial snapshot and then never updates, so a
-- follow made on one device would not reach another.
--
-- Guarded because ALTER PUBLICATION ... ADD TABLE errors if the table is
-- already a member, which would abort re-running this migration.

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.store_follows;
EXCEPTION
  WHEN duplicate_object THEN
    RAISE NOTICE 'store_follows is already in supabase_realtime.';
  WHEN undefined_object THEN
    RAISE NOTICE 'Publication supabase_realtime does not exist; skipping.';
END $$;
