-- Add missing columns to products table
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS quantity INTEGER DEFAULT 0;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS product_type TEXT DEFAULT 'DELIVERY';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS store_name TEXT DEFAULT '';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS store_photo_url TEXT DEFAULT '';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION DEFAULT 0.0;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION DEFAULT 0.0;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS has_offer BOOLEAN DEFAULT FALSE;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS offer_text TEXT DEFAULT '';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- Sync delivery_products
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS quantity INTEGER DEFAULT 0;
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS product_type TEXT DEFAULT 'DELIVERY';
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS store_name TEXT DEFAULT '';
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS store_photo_url TEXT DEFAULT '';
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION DEFAULT 0.0;
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION DEFAULT 0.0;
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS has_offer BOOLEAN DEFAULT FALSE;
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS offer_text TEXT DEFAULT '';
ALTER TABLE public.delivery_products ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- Sync in_store_products
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS quantity INTEGER DEFAULT 0;
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS product_type TEXT DEFAULT 'IN_STORE';
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS store_name TEXT DEFAULT '';
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS store_photo_url TEXT DEFAULT '';
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION DEFAULT 0.0;
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION DEFAULT 0.0;
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS has_offer BOOLEAN DEFAULT FALSE;
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS offer_text TEXT DEFAULT '';
ALTER TABLE public.in_store_products ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;
