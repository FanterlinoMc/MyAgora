-- ============================================================
-- SCOPE STORAGE UPDATE/DELETE per bucket
-- ============================================================
-- 20260314_init_schema.sql:670-676 created
--   "Authenticated Update"  FOR UPDATE USING (auth.role() = 'authenticated')
--   "Authenticated Delete"  FOR DELETE USING (auth.role() = 'authenticated')
-- on storage.objects with no bucket_id condition: any signed-in account could
-- overwrite (upsert) or delete any file in any bucket, including every
-- store's photo.
--
-- ── Real object paths (read from the app before writing this) ──────────────
--
--   bucket          path written                          writer
--   profile-images  <userId>/<ms>.jpg                     storage_service.dart:30-38, via Data/firestore_service.dart:163
--   store-images    stores/<storeId>/store_image.<ext>    add_business_from.dart:452-455, upload :632-637 with upsert: true,
--                                                         delete on rollback :598-601 (the store row exists first, :552-557)
--   post-media      <storeId>/<postId>/<ms>_<name>        post_from.dart:366-374
--   product-images  <ms>_<name>   (bucket root, no folder) Froms/product.dart:773-777, edit_product_fileds.dart:1420-1423
--   review-images   no reachable writer (storage_service.uploadReviewImage has no caller)
--
--   <ms>_<name> comes from media_uploader.dart:142/:715; paths are sanitised
--   by _sanitizeFileName (:739-742), which keeps '/'. No Dart path calls
--   Storage update(); upsert: true and remove() are the only operations that
--   need these policies. web_image_uploader.dart and the video services use
--   Firebase Storage, not Supabase.
--
-- ── New rule (UPDATE and DELETE only) ───────────────────────────────────────
--
--   Every bucket: the uploader (storage.objects.owner = auth.uid()) may update
--   or delete their own object. This is the precedent already applied in
--   20260317_create_posts_bucket.sql:15-21.
--   Plus, by path prefix:
--     profile-images  first folder = your uid
--     store-images    'stores' / <a store you own> /...
--     post-media      <a store you own> /...
--   product-images and review-images have no folder in their path, so they
--   are uploader-only. (Prefix scoping there needs the app to upload under
--   '<storeId>/...'; reported to platform/merchant.)
--
--   The prefix legs keep an owner able to replace or remove their store's
--   photo even when `owner` is NULL (objects from before owner tracking) or
--   was set by another session.
--
-- ── Left unchanged, deliberately (outside this migration's brief) ──────────
--
--   "Public Read Access"   SELECT USING (true)  - buckets are public; reads stay.
--   "Authenticated Upload" INSERT any bucket, any path, for any signed-in user.
--     Still wide: a user can create objects under someone else's folder
--     (cannot overwrite: that is an UPDATE). Reported as a follow-up.
--   post-media's SELECT/INSERT policies from 20260317_create_posts_bucket.sql.
--
-- The two owner-scoped post-media UPDATE/DELETE policies from
-- 20260317_create_posts_bucket.sql:15-21 are dropped and restated inside the
-- per-bucket policies below, so exactly one set of rules applies.
--
-- Idempotent: every policy dropped by name first.
--
-- No `NOTIFY pgrst, 'reload schema'` at the end, on purpose: these are
-- policies on storage.objects, which the Storage API enforces per request.
-- Nothing in PostgREST's schema cache changes.
-- ============================================================

-- ── 1. Drop the bucket-agnostic policies ────────────────────────────────────
DROP POLICY IF EXISTS "Authenticated Update" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated Delete" ON storage.objects;

-- Superseded owner-only post-media policies (restated below).
DROP POLICY IF EXISTS "Allow authenticated users to update their own posts" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to delete their own posts" ON storage.objects;

-- ── 2. profile-images: <userId>/... ─────────────────────────────────────────
DROP POLICY IF EXISTS "profile_images_update_own" ON storage.objects;
CREATE POLICY "profile_images_update_own"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'profile-images'
    AND (
      owner = auth.uid()
      OR (storage.foldername(name))[1] = auth.uid()::text
    )
  )
  WITH CHECK (
    bucket_id = 'profile-images'
    AND (
      owner = auth.uid()
      OR (storage.foldername(name))[1] = auth.uid()::text
    )
  );

DROP POLICY IF EXISTS "profile_images_delete_own" ON storage.objects;
CREATE POLICY "profile_images_delete_own"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'profile-images'
    AND (
      owner = auth.uid()
      OR (storage.foldername(name))[1] = auth.uid()::text
    )
  );

-- ── 3. store-images: stores/<storeId>/... ───────────────────────────────────
DROP POLICY IF EXISTS "store_images_update_store_owner" ON storage.objects;
CREATE POLICY "store_images_update_store_owner"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'store-images'
    AND (
      owner = auth.uid()
      OR (
        (storage.foldername(name))[1] = 'stores'
        AND (storage.foldername(name))[2] IN (
          SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
        )
      )
    )
  )
  WITH CHECK (
    bucket_id = 'store-images'
    AND (
      owner = auth.uid()
      OR (
        (storage.foldername(name))[1] = 'stores'
        AND (storage.foldername(name))[2] IN (
          SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
        )
      )
    )
  );

DROP POLICY IF EXISTS "store_images_delete_store_owner" ON storage.objects;
CREATE POLICY "store_images_delete_store_owner"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'store-images'
    AND (
      owner = auth.uid()
      OR (
        (storage.foldername(name))[1] = 'stores'
        AND (storage.foldername(name))[2] IN (
          SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
        )
      )
    )
  );

-- ── 4. post-media: <storeId>/<postId>/... ───────────────────────────────────
DROP POLICY IF EXISTS "post_media_update_store_owner" ON storage.objects;
CREATE POLICY "post_media_update_store_owner"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'post-media'
    AND (
      owner = auth.uid()
      OR (storage.foldername(name))[1] IN (
        SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
      )
    )
  )
  WITH CHECK (
    bucket_id = 'post-media'
    AND (
      owner = auth.uid()
      OR (storage.foldername(name))[1] IN (
        SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
      )
    )
  );

DROP POLICY IF EXISTS "post_media_delete_store_owner" ON storage.objects;
CREATE POLICY "post_media_delete_store_owner"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'post-media'
    AND (
      owner = auth.uid()
      OR (storage.foldername(name))[1] IN (
        SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
      )
    )
  );

-- ── 5. product-images and review-images: uploader only ─────────────────────
DROP POLICY IF EXISTS "product_review_images_update_uploader" ON storage.objects;
CREATE POLICY "product_review_images_update_uploader"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id IN ('product-images', 'review-images')
    AND owner = auth.uid()
  )
  WITH CHECK (
    bucket_id IN ('product-images', 'review-images')
    AND owner = auth.uid()
  );

DROP POLICY IF EXISTS "product_review_images_delete_uploader" ON storage.objects;
CREATE POLICY "product_review_images_delete_uploader"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id IN ('product-images', 'review-images')
    AND owner = auth.uid()
  );
