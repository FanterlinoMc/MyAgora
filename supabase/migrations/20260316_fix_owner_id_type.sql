-- ============================================================
-- FIX: Change owner_id / user_id columns from UUID to TEXT
-- This allows the app to work with both legacy Firebase UIDs
-- and proper Supabase UUIDs during the migration period.
-- ============================================================

-- 1. DROP FK constraints that enforce UUID type on stores.owner_id
ALTER TABLE public.stores DROP CONSTRAINT IF EXISTS stores_owner_id_fkey;

-- 2. Change stores.owner_id from UUID to TEXT
ALTER TABLE public.stores
  ALTER COLUMN owner_id TYPE TEXT USING owner_id::TEXT;

-- 3. Change stores.id from UUID to TEXT (so it can match owner UUIDs from toMap)
--    Keep using gen_random_uuid() for new rows but allow text values
--    NOTE: Only do this if needed; UUID primary keys are fine to keep
--    The issue is only with owner_id being passed a non-UUID value.

-- 4. Re-add a soft FK check (optional index, no hard constraint since we use TEXT)
CREATE INDEX IF NOT EXISTS idx_stores_owner_id ON public.stores(owner_id);

-- 5. Similarly fix orders.user_id if it's UUID
ALTER TABLE public.orders DROP CONSTRAINT IF EXISTS orders_user_id_fkey;
ALTER TABLE public.orders
  ALTER COLUMN user_id TYPE TEXT USING user_id::TEXT;

CREATE INDEX IF NOT EXISTS idx_orders_user_id ON public.orders(user_id);

-- 6. Fix products tables if they reference store_id as UUID
--    products.store_id should stay TEXT to match stores.id
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'products'
      AND column_name = 'store_id'
      AND data_type = 'uuid'
  ) THEN
    ALTER TABLE public.products
      ALTER COLUMN store_id TYPE TEXT USING store_id::TEXT;
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'delivery_products'
      AND column_name = 'store_id'
      AND data_type = 'uuid'
  ) THEN
    ALTER TABLE public.delivery_products
      ALTER COLUMN store_id TYPE TEXT USING store_id::TEXT;
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'in_store_products'
      AND column_name = 'store_id'
      AND data_type = 'uuid'
  ) THEN
    ALTER TABLE public.in_store_products
      ALTER COLUMN store_id TYPE TEXT USING store_id::TEXT;
  END IF;
END $$;

-- 7. Update RLS policies to use text comparison instead of UUID cast
-- The auth.uid() function returns a UUID, but text comparison works fine.
-- Existing policies using auth.uid()::text or direct comparison remain valid.

-- Done.
SELECT 'Migration 20260316_fix_owner_id_type completed successfully' AS result;
