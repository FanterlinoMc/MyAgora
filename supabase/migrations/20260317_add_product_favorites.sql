-- Add product_id and type to favorites
ALTER TABLE public.favorites ADD COLUMN IF NOT EXISTS product_id UUID REFERENCES public.products(id) ON DELETE CASCADE;
ALTER TABLE public.favorites ADD COLUMN IF NOT EXISTS type TEXT DEFAULT 'store'; -- 'store' or 'product'

-- Drop the unique constraint so a user can favorite both a store and a product
ALTER TABLE public.favorites DROP CONSTRAINT IF EXISTS favorites_user_id_store_id_key;

-- Add new constraints
ALTER TABLE public.favorites ADD CONSTRAINT favorites_user_id_store_id_product_id_type_key UNIQUE(user_id, store_id, product_id, type);
