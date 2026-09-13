-- ============================================================
-- "SAVED BY N": let a store owner read the favourites of their store
-- ============================================================
-- `favorites_own` (init:551-552) is FOR ALL USING (auth.uid() = user_id), so
-- a store owner reading the favourites that point at their store got zero
-- rows: the owner's saved count and customer list were always empty.
--
-- ── What the app reads (accounts, favorite_repository.dart) ────────────────
--
--   getStoreFavoriteCount(storeId)          :298-303  count, filters store_id + type 'store'
--   observeStoreFavoriteCustomers(storeId)  :278-296  realtime stream of `favorites`,
--                                                     filtered in Dart to store_id + type 'store'
--   _hydrateStoreFavoriteCustomers          :305-390  names from public_profiles
--                                                     (id,name,email,photo_url), falling back
--                                                     to users only if the view is missing
--
-- Columns: favorites.id, user_id UUID, store_id UUID, product_id UUID NULL,
-- type TEXT DEFAULT 'store' (20260317_add_product_favorites.sql), created_at.
--
-- ── New rule ────────────────────────────────────────────────────────────────
--
--   An additional SELECT-only policy: rows whose store_id is a store you own.
--   Product favourites carry their product's store_id and are included, which
--   is the same store-level information (who saved something of yours).
--   Writes are unchanged: `favorites_own` still limits insert/update/delete to
--   your own rows. The stream, now RLS-filtered, delivers the store's rows to
--   the owner.
--
--   Names: this grants the favourite rows (user ids) only. Names and photos
--   come through public_profiles, whose email and phone are always NULL
--   (20260912_protect_user_contact.sql:160-177). can_read_user_row is NOT
--   widened, so favouriting a store does not expose contact details.
--
-- Idempotent: dropped by name first.
-- ============================================================

DROP POLICY IF EXISTS "favorites_select_store_owner" ON public.favorites;
CREATE POLICY "favorites_select_store_owner"
  ON public.favorites
  FOR SELECT
  TO authenticated
  USING (
    store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );

CREATE INDEX IF NOT EXISTS idx_favorites_store_id ON public.favorites (store_id);

NOTIFY pgrst, 'reload schema';
