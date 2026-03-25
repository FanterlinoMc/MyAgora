-- ============================================================
-- FIX: STORES & ORDERS FOREIGN KEYS
-- Redirect FKs to auth.users instead of public.users to ensure
-- stability when public profile rows are delayed or missing.
-- ============================================================

-- 1. STORES
-- Drop the existing constraint that points to public.users
ALTER TABLE public.stores 
DROP CONSTRAINT IF EXISTS stores_owner_id_fkey;

-- Add new constraint pointing directly to auth.users
ALTER TABLE public.stores
ADD CONSTRAINT stores_owner_id_fkey 
FOREIGN KEY (owner_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- 2. ORDERS
-- Drop the existing constraint
ALTER TABLE public.orders
DROP CONSTRAINT IF EXISTS orders_user_id_fkey;

-- Add new constraint pointing directly to auth.users
ALTER TABLE public.orders
ADD CONSTRAINT orders_user_id_fkey
FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

-- 3. ENSURE RLS POLICIES ARE MATCHED
-- The existing policies in init_schema.sql already use auth.uid(), 
-- so they will work correctly with the new FKs.

-- 4. MANUALLY SYNC ANY MISSING USERS (Again, just in case)
INSERT INTO public.users (id, email, name, photo_url, role, created_at, updated_at)
SELECT 
  id, 
  email, 
  COALESCE(raw_user_meta_data->>'full_name', raw_user_meta_data->>'name', ''),
  COALESCE(raw_user_meta_data->>'avatar_url', raw_user_meta_data->>'picture', NULL),
  'customer',
  created_at, 
  NOW()
FROM auth.users
ON CONFLICT (id) DO NOTHING;
