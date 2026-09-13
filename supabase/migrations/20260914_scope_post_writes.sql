-- ============================================================
-- SCOPE POST WRITES to the author and the store's owner
-- ============================================================
-- 20260317_add_posts_policies.sql:18-33 let ANY authenticated user
--   * insert a post as anyone, for any store  (WITH CHECK (true))
--   * update any post                          (USING (true))
--   * delete any post                          (USING (true))
-- and init:565-566 `posts_write_auth` (INSERT, auth.uid() = user_id) sits
-- beside them, so the wide ones won.
--
-- ── Every client write to public.posts (read before writing this) ──────────
--
--   INSERT  shopping_feed_repository.dart:18 createPost, from
--           providers/shoppingfeed_pro.dart:76-113, from the composer
--           Widgets/Froms/post_from.dart:393-405. It writes
--           user_id = SupabaseClientManager().userId (the signed-in uid) and
--           store_id = appStoreStreamProvider's store, which is the store
--           row whose owner_id is that uid.
--   DELETE  shopping_feed_repository.dart:103 deletePost. No caller today.
--   UPDATE  none. The like path does NOT update posts from the client:
--           LikeRepository writes `likes` only, and posts.likes_count is
--           recomputed by trigger likes_sync_post_count ->
--           sync_post_likes_count(), SECURITY DEFINER, OWNER postgres
--           (20260907_wire_post_likes.sql:68-120). The old read-modify-write
--           ShoppingFeedRepository.likePost was deleted (repository :93-100),
--           and providers/post_likes_provider.dart has no insert/update/
--           upsert/delete/rpc call.
--   Generic: lib/compat/firestore_adapter.dart:102,130 (platform) can
--           write any table by name; it is subject to the same policies.
--
-- ── New rule ────────────────────────────────────────────────────────────────
--
--   SELECT  unchanged: public.
--   INSERT  you are the author (user_id = auth.uid()) AND the post is for a
--           store you own. A shopper can no longer post as a store.
--   UPDATE  the author or the owner of the post's store, and the row must
--   DELETE  still satisfy that after the update (no moving a post to a store
--           you don't own). posts.user_id is nullable (init:271, ON DELETE
--           SET NULL), so the store-owner leg is what keeps orphaned posts
--           manageable.
--
-- Not closed here: an author can still set likes_count on insert/update;
-- the trigger only recomputes it when a like changes.
--
-- Idempotent: every policy is dropped by name first.
-- ============================================================

-- ── 1. Drop the wide policies (and the INSERT policy being replaced) ───────
DROP POLICY IF EXISTS "Allow authenticated users to insert posts" ON public.posts;
DROP POLICY IF EXISTS "Allow users to update their own posts"     ON public.posts;
DROP POLICY IF EXISTS "Allow users to delete their own posts"     ON public.posts;
DROP POLICY IF EXISTS "posts_write_auth"                          ON public.posts;

-- ── 2. Scoped write policies ────────────────────────────────────────────────
DROP POLICY IF EXISTS "posts_insert_author_store_owner" ON public.posts;
CREATE POLICY "posts_insert_author_store_owner"
  ON public.posts
  FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = user_id
    AND store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );

DROP POLICY IF EXISTS "posts_update_author_or_store_owner" ON public.posts;
CREATE POLICY "posts_update_author_or_store_owner"
  ON public.posts
  FOR UPDATE
  TO authenticated
  USING (
    auth.uid() = user_id
    OR store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  )
  WITH CHECK (
    auth.uid() = user_id
    OR store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );

DROP POLICY IF EXISTS "posts_delete_author_or_store_owner" ON public.posts;
CREATE POLICY "posts_delete_author_or_store_owner"
  ON public.posts
  FOR DELETE
  TO authenticated
  USING (
    auth.uid() = user_id
    OR store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );

-- ── 3. Reads stay public (both existing SELECT policies are left as is) ────
-- "Allow public read access for posts" (add_posts_policies.sql:12-14) and
-- "posts_select_all" (init:563-564) both USING (true).

ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;

NOTIFY pgrst, 'reload schema';
