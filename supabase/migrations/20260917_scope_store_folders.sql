-- ============================================================
-- SCOPE STORAGE UPLOADS (INSERT) per bucket and folder
-- ============================================================
-- STATUS.md §3 (backend): "a signed-in user can create files in another
-- store's folder". 20260914_scope_storage_objects.sql (applied) scoped UPDATE
-- and DELETE and deliberately left two INSERT policies wide:
--   "Authenticated Upload"                        init:666-668   any bucket, any path
--   "Allow authenticated users to upload posts"   20260317_create_posts_bucket.sql:11-13
--                                                 any path in post-media
-- Both are dropped here by name. Only INSERT changes: the UPDATE / DELETE
-- policies from 0914 and every SELECT policy are left as they are.
--
-- ── Every upload path in the app today (read before writing this) ─────────
--
--   bucket          path                                   writer
--   profile-images  <auth uid>/<ms>.jpg                    SupabaseStorageService.uploadProfileImage
--                                                          (storage_service.dart), via FirestoreService.
--                                                          updateUserProfile, from user_profile_form.dart
--                                                          and edit_profile_screen.dart (the signed-in uid)
--   store-images    stores/<storeId>/store_image.<ext>     add_business_from.dart _uploadMedia, upsert: true;
--                                                          the store row is saved first (saveStoreDraft), then
--                                                          _buildStoreImageObjectPath(saveResult.store.id)
--   post-media      <storeId>/<uuid>/<ms>_<name>           post_from.dart _handlePost; storeId = the
--                                                          owner's store (appStoreStreamProvider)
--   product-images  <ms>_<name>  (bucket root, NO folder)  Froms/product.dart and edit_product_fileds.dart,
--                                                          both via MediaUploaderHelper.uploadToSupabaseStorage
--                                                          with no objectPath; both require the caller's store
--   review-images   none reachable (uploadReviewImage has no caller)
--
--   Paths pass MediaUploaderHelper._sanitizeFileName, which keeps '/'.
--   Not Supabase: web_image_uploader.dart, cdn_integration_service.dart,
--   video_cache_service.dart and video_prefetch_service.dart import the real
--   package:firebase_storage. lib/compat/firebase_storage_adapter.dart (a
--   Supabase shim with bucket 'media') has no importer.
--
-- ── New INSERT rule ─────────────────────────────────────────────────────────
--
--   profile-images  first folder = your uid
--   store-images    'stores' / <a store you own> / ...
--   post-media      <a store you own> / ...
--   product-images  <a store you own> / ...            (the path merchant should move to)
--                   OR the bucket root, only if you own a store  (today's path, kept working)
--   review-images   no client INSERT
--   any other bucket  no client INSERT (block 0 lists any that exist)
--
-- "A store you own" = public.stores.owner_id = auth.uid()::text, read with the
-- uploader's rights. That works because stores_select_all is USING (true);
-- block 0 aborts if that read policy is gone, since every store-scoped upload
-- would then be refused.
--
-- Residual gap, reported to merchant/platform: any store owner can still add a
-- file at the product-images ROOT. Once product images upload under
-- '<storeId>/...', the root leg can be dropped.
--
-- An upload with upsert: true (store-images) needs this INSERT policy plus
-- store_images_update_store_owner (0914), which allows the same prefix.
--
-- No `NOTIFY pgrst`: storage policies are enforced by the Storage API per
-- request; PostgREST's schema cache is not involved.
-- Wrapped in one transaction: any RAISE EXCEPTION changes nothing.
-- ============================================================

BEGIN;

-- ── 0. Opening checks ───────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_extra   TEXT;
BEGIN
  IF to_regclass('storage.objects') IS NULL THEN
    RAISE EXCEPTION 'scope_store_folders aborted: storage.objects does not exist.';
  END IF;

  IF to_regprocedure('storage.foldername(text)') IS NULL THEN
    RAISE EXCEPTION 'scope_store_folders aborted: storage.foldername(text) does not exist.';
  END IF;

  SELECT string_agg(c, ', ')
    INTO v_missing
  FROM unnest(ARRAY['id', 'owner_id']) AS c
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public' AND ic.table_name = 'stores' AND ic.column_name = c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'scope_store_folders aborted: public.stores lacks column(s): %', v_missing;
  END IF;

  -- 20260914_scope_storage_objects.sql must be applied (its UPDATE/DELETE
  -- policies are what upsert and delete rely on).
  SELECT string_agg(req.p, ', ')
    INTO v_missing
  FROM unnest(ARRAY[
    'profile_images_update_own',
    'profile_images_delete_own',
    'store_images_update_store_owner',
    'store_images_delete_store_owner',
    'post_media_update_store_owner',
    'post_media_delete_store_owner',
    'product_review_images_update_uploader',
    'product_review_images_delete_uploader'
  ]) AS req (p)
  WHERE NOT EXISTS (
    SELECT 1 FROM pg_policies pp
    WHERE pp.schemaname = 'storage' AND pp.tablename = 'objects' AND pp.policyname = req.p
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'scope_store_folders aborted: apply 20260914_scope_storage_objects.sql first (missing: %).', v_missing;
  END IF;

  -- The policies below read public.stores as the uploader.
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies pp
    WHERE pp.schemaname = 'public'
      AND pp.tablename = 'stores'
      AND pp.cmd IN ('SELECT', 'ALL')
      AND pp.permissive = 'PERMISSIVE'
      AND btrim(pp.qual) = 'true'
      AND (pp.roles && ARRAY['public', 'authenticated']::name[])
  ) THEN
    RAISE EXCEPTION 'scope_store_folders aborted: public.stores is not readable by every signed-in user (stores_select_all); store-scoped uploads would all be refused.';
  END IF;

  SELECT string_agg(b.id, ', ')
    INTO v_extra
  FROM storage.buckets b
  WHERE b.id NOT IN ('profile-images', 'store-images', 'post-media',
                     'product-images', 'review-images');
  IF v_extra IS NOT NULL THEN
    RAISE NOTICE 'Bucket(s) outside the app''s five lose client uploads after this migration: %', v_extra;
  END IF;
END $$;


-- ── 1. Drop the wide INSERT policies ────────────────────────────────────────

DROP POLICY IF EXISTS "Authenticated Upload" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to upload posts" ON storage.objects;


-- ── 2. profile-images: <uid>/... ────────────────────────────────────────────

DROP POLICY IF EXISTS "profile_images_insert_own" ON storage.objects;
CREATE POLICY "profile_images_insert_own"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'profile-images'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );


-- ── 3. store-images: stores/<owned storeId>/... ─────────────────────────────

DROP POLICY IF EXISTS "store_images_insert_store_owner" ON storage.objects;
CREATE POLICY "store_images_insert_store_owner"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'store-images'
    AND (storage.foldername(name))[1] = 'stores'
    AND (storage.foldername(name))[2] IN (
      SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );


-- ── 4. post-media: <owned storeId>/... ──────────────────────────────────────

DROP POLICY IF EXISTS "post_media_insert_store_owner" ON storage.objects;
CREATE POLICY "post_media_insert_store_owner"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'post-media'
    AND (storage.foldername(name))[1] IN (
      SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );


-- ── 5. product-images: <owned storeId>/..., or the root for a store owner ──

DROP POLICY IF EXISTS "product_images_insert_store_owner" ON storage.objects;
CREATE POLICY "product_images_insert_store_owner"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'product-images'
    AND (
      (storage.foldername(name))[1] IN (
        SELECT s.id::text FROM public.stores s WHERE s.owner_id = auth.uid()::text
      )
      OR (
        -- Today's path: a bare file name at the bucket root. Remove this leg
        -- once both product forms pass objectPath '<storeId>/...'.
        strpos(name, '/') = 0
        AND EXISTS (
          SELECT 1 FROM public.stores s WHERE s.owner_id = auth.uid()::text
        )
      )
    )
  );


-- ── 6. review-images: no INSERT policy (no reachable writer) ────────────────


-- ── 7. Closing assertion: no other INSERT policy keeps uploads open ────────

DO $$
DECLARE
  v_extra TEXT;
BEGIN
  SELECT string_agg(format('%s (roles %s, check %s)', pp.policyname, pp.roles, pp.with_check), '; ')
    INTO v_extra
  FROM pg_policies pp
  WHERE pp.schemaname = 'storage'
    AND pp.tablename = 'objects'
    AND pp.cmd IN ('INSERT', 'ALL')
    AND pp.permissive = 'PERMISSIVE'
    AND pp.policyname NOT IN (
      'profile_images_insert_own',
      'store_images_insert_store_owner',
      'post_media_insert_store_owner',
      'product_images_insert_store_owner'
    );
  IF v_extra IS NOT NULL THEN
    RAISE EXCEPTION 'scope_store_folders aborted: other INSERT/ALL policies on storage.objects would keep uploads open: %. Nothing was changed; report them to the lead.', v_extra;
  END IF;
END $$;

COMMIT;


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. The INSERT policies on storage.objects are exactly the four:
--      SELECT policyname, cmd, roles, with_check
--      FROM pg_policies
--      WHERE schemaname = 'storage' AND tablename = 'objects'
--        AND cmd IN ('INSERT', 'ALL')
--      ORDER BY policyname;
--    Expect post_media_insert_store_owner, product_images_insert_store_owner,
--    profile_images_insert_own, store_images_insert_store_owner; all INSERT,
--    roles {authenticated}.
--
-- 2. The wide ones are gone:
--      SELECT count(*) FROM pg_policies
--      WHERE schemaname = 'storage' AND tablename = 'objects'
--        AND policyname IN ('Authenticated Upload',
--                           'Allow authenticated users to upload posts');
--    Expect 0.
--
-- 3. The 0914 UPDATE/DELETE policies are untouched:
--      SELECT policyname, cmd FROM pg_policies
--      WHERE schemaname = 'storage' AND tablename = 'objects'
--        AND cmd IN ('UPDATE', 'DELETE')
--      ORDER BY policyname;
--    Expect the eight *_update_* / *_delete_* policies from 0914.
--
-- 4. Existing objects that sit outside the new rule (not blocked, only
--    informative: a new upload at such a path would now be refused):
--      SELECT bucket_id, count(*) FROM storage.objects o
--      WHERE (bucket_id = 'post-media'
--             AND NOT EXISTS (SELECT 1 FROM public.stores s
--                             WHERE s.id::text = (storage.foldername(o.name))[1]))
--         OR (bucket_id = 'store-images'
--             AND (storage.foldername(o.name))[1] IS DISTINCT FROM 'stores')
--         OR bucket_id NOT IN ('profile-images', 'store-images', 'post-media',
--                              'product-images', 'review-images')
--      GROUP BY bucket_id;
--
-- SIGNED-IN TESTS (writes; not read-only):
--   a. As a store owner: change the store photo (edit store), publish a post
--      with a photo, add a product with a photo, edit a product's photo.
--      All four save.
--   b. As any user: change the profile photo. It saves.
--   c. As a shopper with no store: open "open a store" and finish it with a
--      photo. The store is created, then the photo uploads (row first).
--   d. Refusals, from a signed-in session with the anon key (Storage API):
--      upload to post-media/<another store's id>/x.jpg, to
--      store-images/stores/<another store's id>/x.jpg, to
--      profile-images/<another uid>/x.jpg, and (as a shopper with no store)
--      to product-images/x.jpg. Each returns 403 / "new row violates
--      row-level security policy".
-- ============================================================
