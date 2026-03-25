-- Add custom product type columns to stores table if they don't exist
ALTER TABLE public.stores ADD COLUMN IF NOT EXISTS "productType0" TEXT DEFAULT '';
ALTER TABLE public.stores ADD COLUMN IF NOT EXISTS "productType1" TEXT DEFAULT '';
ALTER TABLE public.stores ADD COLUMN IF NOT EXISTS "productType2" TEXT DEFAULT '';
ALTER TABLE public.stores ADD COLUMN IF NOT EXISTS "productType3" TEXT DEFAULT '';

-- Add product_type column if it doesn't exist (enum-like string)
ALTER TABLE public.stores ADD COLUMN IF NOT EXISTS product_type TEXT DEFAULT 'DELIVERY';

-- Ensure users table has necessary columns for FK constraints
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'customer';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE;
