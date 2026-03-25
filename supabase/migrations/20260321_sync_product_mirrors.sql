-- Keep products, delivery_products, and in_store_products synchronized.
-- This fixes older data where products were created in `products` but never
-- mirrored into the type-specific tables that the in-store menu reads.

-- 1. Backfill missing main products from type-specific tables.
INSERT INTO public.products (
  id,
  store_id,
  name,
  description,
  price,
  photo_url,
  category,
  product_type,
  quantity,
  store_name,
  store_photo_url,
  latitude,
  longitude,
  has_offer,
  offer_text,
  is_available,
  is_active,
  metadata,
  created_at,
  updated_at
)
SELECT
  isp.id,
  isp.store_id,
  isp.name,
  isp.description,
  isp.price,
  isp.photo_url,
  isp.category,
  COALESCE(NULLIF(isp.product_type, ''), 'IN_STORE'),
  isp.quantity,
  isp.store_name,
  isp.store_photo_url,
  isp.latitude,
  isp.longitude,
  isp.has_offer,
  isp.offer_text,
  isp.is_available,
  COALESCE(isp.is_active, TRUE),
  COALESCE(isp.metadata, '{}'::jsonb),
  COALESCE(isp.created_at, timezone('utc', now())),
  COALESCE(isp.updated_at, timezone('utc', now()))
FROM public.in_store_products isp
LEFT JOIN public.products p ON p.id = isp.id
WHERE p.id IS NULL
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.products (
  id,
  store_id,
  name,
  description,
  price,
  photo_url,
  category,
  product_type,
  quantity,
  store_name,
  store_photo_url,
  latitude,
  longitude,
  has_offer,
  offer_text,
  is_available,
  is_active,
  metadata,
  created_at,
  updated_at
)
SELECT
  dp.id,
  dp.store_id,
  dp.name,
  dp.description,
  dp.price,
  dp.photo_url,
  dp.category,
  COALESCE(NULLIF(dp.product_type, ''), 'DELIVERY'),
  dp.quantity,
  dp.store_name,
  dp.store_photo_url,
  dp.latitude,
  dp.longitude,
  dp.has_offer,
  dp.offer_text,
  dp.is_available,
  COALESCE(dp.is_active, TRUE),
  COALESCE(dp.metadata, '{}'::jsonb),
  COALESCE(dp.created_at, timezone('utc', now())),
  COALESCE(dp.updated_at, timezone('utc', now()))
FROM public.delivery_products dp
LEFT JOIN public.products p ON p.id = dp.id
WHERE p.id IS NULL
ON CONFLICT (id) DO NOTHING;

-- 2. Backfill type-specific tables from products.
INSERT INTO public.in_store_products (
  id,
  store_id,
  name,
  description,
  price,
  photo_url,
  category,
  product_type,
  quantity,
  store_name,
  store_photo_url,
  latitude,
  longitude,
  has_offer,
  offer_text,
  is_available,
  is_active,
  metadata,
  created_at,
  updated_at
)
SELECT
  p.id,
  p.store_id,
  p.name,
  p.description,
  p.price,
  p.photo_url,
  p.category,
  'IN_STORE',
  p.quantity,
  p.store_name,
  p.store_photo_url,
  p.latitude,
  p.longitude,
  p.has_offer,
  p.offer_text,
  p.is_available,
  COALESCE(p.is_active, TRUE),
  COALESCE(p.metadata, '{}'::jsonb),
  p.created_at,
  p.updated_at
FROM public.products p
LEFT JOIN public.in_store_products isp ON isp.id = p.id
WHERE isp.id IS NULL
  AND upper(replace(COALESCE(p.product_type, 'DELIVERY'), '-', '_')) = 'IN_STORE'
ON CONFLICT (id) DO UPDATE SET
  store_id = EXCLUDED.store_id,
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  price = EXCLUDED.price,
  photo_url = EXCLUDED.photo_url,
  category = EXCLUDED.category,
  product_type = EXCLUDED.product_type,
  quantity = EXCLUDED.quantity,
  store_name = EXCLUDED.store_name,
  store_photo_url = EXCLUDED.store_photo_url,
  latitude = EXCLUDED.latitude,
  longitude = EXCLUDED.longitude,
  has_offer = EXCLUDED.has_offer,
  offer_text = EXCLUDED.offer_text,
  is_available = EXCLUDED.is_available,
  is_active = EXCLUDED.is_active,
  metadata = EXCLUDED.metadata,
  updated_at = EXCLUDED.updated_at;

INSERT INTO public.delivery_products (
  id,
  product_id,
  store_id,
  name,
  description,
  price,
  photo_url,
  category,
  product_type,
  quantity,
  store_name,
  store_photo_url,
  latitude,
  longitude,
  has_offer,
  offer_text,
  is_available,
  is_active,
  metadata,
  created_at,
  updated_at
)
SELECT
  p.id,
  p.id,
  p.store_id,
  p.name,
  p.description,
  p.price,
  p.photo_url,
  p.category,
  'DELIVERY',
  p.quantity,
  p.store_name,
  p.store_photo_url,
  p.latitude,
  p.longitude,
  p.has_offer,
  p.offer_text,
  p.is_available,
  COALESCE(p.is_active, TRUE),
  COALESCE(p.metadata, '{}'::jsonb),
  p.created_at,
  p.updated_at
FROM public.products p
LEFT JOIN public.delivery_products dp ON dp.id = p.id
WHERE dp.id IS NULL
  AND upper(replace(COALESCE(p.product_type, 'DELIVERY'), '-', '_')) <> 'IN_STORE'
ON CONFLICT (id) DO UPDATE SET
  product_id = EXCLUDED.product_id,
  store_id = EXCLUDED.store_id,
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  price = EXCLUDED.price,
  photo_url = EXCLUDED.photo_url,
  category = EXCLUDED.category,
  product_type = EXCLUDED.product_type,
  quantity = EXCLUDED.quantity,
  store_name = EXCLUDED.store_name,
  store_photo_url = EXCLUDED.store_photo_url,
  latitude = EXCLUDED.latitude,
  longitude = EXCLUDED.longitude,
  has_offer = EXCLUDED.has_offer,
  offer_text = EXCLUDED.offer_text,
  is_available = EXCLUDED.is_available,
  is_active = EXCLUDED.is_active,
  metadata = EXCLUDED.metadata,
  updated_at = EXCLUDED.updated_at;

-- 3. Source-of-truth sync from public.products.
CREATE OR REPLACE FUNCTION public.sync_product_mirror_from_products()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_product_type TEXT;
BEGIN
  IF TG_OP = 'DELETE' THEN
    DELETE FROM public.delivery_products WHERE id = OLD.id;
    DELETE FROM public.in_store_products WHERE id = OLD.id;
    RETURN OLD;
  END IF;

  v_product_type := upper(replace(COALESCE(NEW.product_type, 'DELIVERY'), '-', '_'));

  IF v_product_type = 'IN_STORE' THEN
    INSERT INTO public.in_store_products (
      id,
      store_id,
      name,
      description,
      price,
      photo_url,
      category,
      product_type,
      quantity,
      store_name,
      store_photo_url,
      latitude,
      longitude,
      has_offer,
      offer_text,
      is_available,
      is_active,
      metadata,
      created_at,
      updated_at
    )
    VALUES (
      NEW.id,
      NEW.store_id,
      NEW.name,
      NEW.description,
      NEW.price,
      NEW.photo_url,
      NEW.category,
      'IN_STORE',
      NEW.quantity,
      NEW.store_name,
      NEW.store_photo_url,
      NEW.latitude,
      NEW.longitude,
      NEW.has_offer,
      NEW.offer_text,
      NEW.is_available,
      COALESCE(NEW.is_active, TRUE),
      COALESCE(NEW.metadata, '{}'::jsonb),
      NEW.created_at,
      NEW.updated_at
    )
    ON CONFLICT (id) DO UPDATE SET
      store_id = EXCLUDED.store_id,
      name = EXCLUDED.name,
      description = EXCLUDED.description,
      price = EXCLUDED.price,
      photo_url = EXCLUDED.photo_url,
      category = EXCLUDED.category,
      product_type = EXCLUDED.product_type,
      quantity = EXCLUDED.quantity,
      store_name = EXCLUDED.store_name,
      store_photo_url = EXCLUDED.store_photo_url,
      latitude = EXCLUDED.latitude,
      longitude = EXCLUDED.longitude,
      has_offer = EXCLUDED.has_offer,
      offer_text = EXCLUDED.offer_text,
      is_available = EXCLUDED.is_available,
      is_active = EXCLUDED.is_active,
      metadata = EXCLUDED.metadata,
      updated_at = EXCLUDED.updated_at;

    DELETE FROM public.delivery_products WHERE id = NEW.id;
  ELSE
    INSERT INTO public.delivery_products (
      id,
      product_id,
      store_id,
      name,
      description,
      price,
      photo_url,
      category,
      product_type,
      quantity,
      store_name,
      store_photo_url,
      latitude,
      longitude,
      has_offer,
      offer_text,
      is_available,
      is_active,
      metadata,
      created_at,
      updated_at
    )
    VALUES (
      NEW.id,
      NEW.id,
      NEW.store_id,
      NEW.name,
      NEW.description,
      NEW.price,
      NEW.photo_url,
      NEW.category,
      'DELIVERY',
      NEW.quantity,
      NEW.store_name,
      NEW.store_photo_url,
      NEW.latitude,
      NEW.longitude,
      NEW.has_offer,
      NEW.offer_text,
      NEW.is_available,
      COALESCE(NEW.is_active, TRUE),
      COALESCE(NEW.metadata, '{}'::jsonb),
      NEW.created_at,
      NEW.updated_at
    )
    ON CONFLICT (id) DO UPDATE SET
      product_id = EXCLUDED.product_id,
      store_id = EXCLUDED.store_id,
      name = EXCLUDED.name,
      description = EXCLUDED.description,
      price = EXCLUDED.price,
      photo_url = EXCLUDED.photo_url,
      category = EXCLUDED.category,
      product_type = EXCLUDED.product_type,
      quantity = EXCLUDED.quantity,
      store_name = EXCLUDED.store_name,
      store_photo_url = EXCLUDED.store_photo_url,
      latitude = EXCLUDED.latitude,
      longitude = EXCLUDED.longitude,
      has_offer = EXCLUDED.has_offer,
      offer_text = EXCLUDED.offer_text,
      is_available = EXCLUDED.is_available,
      is_active = EXCLUDED.is_active,
      metadata = EXCLUDED.metadata,
      updated_at = EXCLUDED.updated_at;

    DELETE FROM public.in_store_products WHERE id = NEW.id;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tr_sync_product_mirror_from_products ON public.products;
CREATE TRIGGER tr_sync_product_mirror_from_products
AFTER INSERT OR UPDATE OR DELETE ON public.products
FOR EACH ROW
EXECUTE PROCEDURE public.sync_product_mirror_from_products();

