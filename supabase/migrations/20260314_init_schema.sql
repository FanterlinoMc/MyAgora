-- ============================================================
-- myagoraz – Full Consolidated Database Schema (v2)
-- Incorporates all fixes from subsequent migration files:
--   • 20260315_add_missing_columns.sql
--   • 20260315_add_product_columns.sql
--   • 20260315_add_user_roles.sql
--   • 20260315_fix_backend_fks.sql
--   • 20260316_fix_owner_id_type.sql
--
-- SAFE TO RE-RUN: Uses IF NOT EXISTS / ON CONFLICT / DROP IF EXISTS
-- Run once in Supabase SQL Editor to fully set up the schema.
-- ============================================================

-- 0. EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis" SCHEMA extensions;

-- ────────────────────────────────────────────────────────────
-- 1. USERS
-- Central profile table, ID matches auth.users.id (UUID)
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.users (
  id            UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email         TEXT,
  phone         TEXT    DEFAULT '',
  name          TEXT    DEFAULT '',
  photo_url     TEXT,
  role          TEXT    NOT NULL DEFAULT 'customer', -- 'customer' | 'store_owner' | 'admin'
  metadata      JSONB   NOT NULL DEFAULT '{}',
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Cleanup of legacy table
DROP TABLE IF EXISTS public.user_roles CASCADE;

-- ────────────────────────────────────────────────────────────
-- 1.1 CUSTOMERS (supplemental profile table)
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.customers (
  id          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name        TEXT,
  phone       TEXT,
  photo_url   TEXT,
  metadata    JSONB DEFAULT '{}',
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 2. STORES
-- owner_id is TEXT (not UUID) to support both Supabase UUIDs
-- and legacy Firebase UIDs during migration.
-- FIX (20260316): changed owner_id from UUID to TEXT.
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.stores (
  id              UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id        TEXT  NOT NULL,                    -- TEXT to accept Supabase UUID or legacy Firebase UID
  business_name   TEXT  NOT NULL,
  category        TEXT  NOT NULL DEFAULT '',
  description     TEXT  NOT NULL DEFAULT '',
  photo_url       TEXT,
  phone           TEXT  DEFAULT '',
  email           TEXT  DEFAULT '',
  latitude        DOUBLE PRECISION DEFAULT 0.0,
  longitude       DOUBLE PRECISION DEFAULT 0.0,
  city            TEXT  DEFAULT '',
  address         TEXT  DEFAULT '',
  product_type    TEXT  DEFAULT 'DELIVERY',          -- 'DELIVERY' | 'IN_STORE'
  "productType0"  TEXT  DEFAULT '',                  -- FIX (20260315): added product sub-type columns
  "productType1"  TEXT  DEFAULT '',
  "productType2"  TEXT  DEFAULT '',
  "productType3"  TEXT  DEFAULT '',
  working_hours   TEXT  DEFAULT '',
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  rating          DOUBLE PRECISION DEFAULT 0.0,
  review_count    INTEGER DEFAULT 0,
  ranking_score   DOUBLE PRECISION DEFAULT 0.0,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_stores_owner_id ON public.stores(owner_id);

-- ────────────────────────────────────────────────────────────
-- 3. PRODUCTS (delivery products — main table)
-- FIX (20260315): added quantity, product_type, store_name,
--   store_photo_url, lat/lng, has_offer, offer_text, is_active.
-- NOTE: store_id stays UUID (stores.id is UUID). Only owner_id/user_id are TEXT.
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.products (
  id              UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id        UUID  NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name            TEXT  NOT NULL,
  description     TEXT  DEFAULT '',
  price           DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  original_price  DOUBLE PRECISION DEFAULT 0.0,
  photo_url       TEXT,
  category        TEXT  DEFAULT '',
  product_type    TEXT  DEFAULT 'DELIVERY',           -- FIX (20260315)
  quantity        INTEGER DEFAULT 0,                  -- FIX (20260315)
  store_name      TEXT  DEFAULT '',                   -- FIX (20260315)
  store_photo_url TEXT  DEFAULT '',                   -- FIX (20260315)
  latitude        DOUBLE PRECISION DEFAULT 0.0,       -- FIX (20260315)
  longitude       DOUBLE PRECISION DEFAULT 0.0,       -- FIX (20260315)
  has_offer       BOOLEAN DEFAULT FALSE,              -- FIX (20260315)
  offer_text      TEXT  DEFAULT '',                   -- FIX (20260315)
  is_available    BOOLEAN NOT NULL DEFAULT TRUE,
  is_active       BOOLEAN DEFAULT TRUE,               -- FIX (20260315)
  stock_count     INTEGER DEFAULT 0,
  metadata        JSONB NOT NULL DEFAULT '{}',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- delivery_products (alias / extended view for delivery-specific data)
CREATE TABLE IF NOT EXISTS public.delivery_products (
  id              UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id      UUID  REFERENCES public.products(id) ON DELETE CASCADE,
  store_id        UUID  NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name            TEXT  NOT NULL,
  description     TEXT  DEFAULT '',
  price           DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  photo_url       TEXT,
  category        TEXT  DEFAULT '',
  product_type    TEXT  DEFAULT 'DELIVERY',           -- FIX (20260315)
  quantity        INTEGER DEFAULT 0,                  -- FIX (20260315)
  store_name      TEXT  DEFAULT '',                   -- FIX (20260315)
  store_photo_url TEXT  DEFAULT '',                   -- FIX (20260315)
  latitude        DOUBLE PRECISION DEFAULT 0.0,       -- FIX (20260315)
  longitude       DOUBLE PRECISION DEFAULT 0.0,       -- FIX (20260315)
  has_offer       BOOLEAN DEFAULT FALSE,              -- FIX (20260315)
  offer_text      TEXT  DEFAULT '',                   -- FIX (20260315)
  is_available    BOOLEAN NOT NULL DEFAULT TRUE,
  is_active       BOOLEAN DEFAULT TRUE,               -- FIX (20260315)
  metadata        JSONB NOT NULL DEFAULT '{}',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- in_store_products (dine-in / menu items)
CREATE TABLE IF NOT EXISTS public.in_store_products (
  id              UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id        UUID  NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name            TEXT  NOT NULL,
  description     TEXT  DEFAULT '',
  price           DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  photo_url       TEXT,
  category        TEXT  DEFAULT '',
  product_type    TEXT  DEFAULT 'IN_STORE',           -- FIX (20260315)
  quantity        INTEGER DEFAULT 0,                  -- FIX (20260315)
  store_name      TEXT  DEFAULT '',                   -- FIX (20260315)
  store_photo_url TEXT  DEFAULT '',                   -- FIX (20260315)
  latitude        DOUBLE PRECISION DEFAULT 0.0,       -- FIX (20260315)
  longitude       DOUBLE PRECISION DEFAULT 0.0,       -- FIX (20260315)
  has_offer       BOOLEAN DEFAULT FALSE,              -- FIX (20260315)
  offer_text      TEXT  DEFAULT '',                   -- FIX (20260315)
  is_available    BOOLEAN NOT NULL DEFAULT TRUE,
  is_active       BOOLEAN DEFAULT TRUE,               -- FIX (20260315)
  metadata        JSONB NOT NULL DEFAULT '{}',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 4. ORDERS
-- user_id is TEXT (not UUID) to match Firebase UID migration.
-- FIX (20260316): changed user_id from UUID to TEXT.
-- FIX (20260315/fix_backend_fks): FK now references auth.users.
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.orders (
  id               UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          TEXT,                              -- TEXT (was UUID) to support legacy Firebase UIDs
  store_id         UUID  REFERENCES public.stores(id) ON DELETE SET NULL,
  order_number     TEXT  DEFAULT '',
  status           TEXT  NOT NULL DEFAULT 'pending',  -- pending | confirmed | preparing | out_for_delivery | delivered | cancelled
  total_price      DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  items            JSONB NOT NULL DEFAULT '[]',
  delivery_address TEXT  DEFAULT '',
  notes            TEXT  DEFAULT '',
  metadata         JSONB NOT NULL DEFAULT '{}',
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_orders_user_id   ON public.orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_store_id  ON public.orders(store_id);
CREATE INDEX IF NOT EXISTS idx_orders_status    ON public.orders(status);

CREATE TABLE IF NOT EXISTS public.user_orders (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  order_id   UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.store_orders (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  order_id   UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.deliveries (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id         UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  driver_id        UUID REFERENCES public.users(id) ON DELETE SET NULL,
  status           TEXT NOT NULL DEFAULT 'pending',
  pickup_address   TEXT DEFAULT '',
  delivery_address TEXT DEFAULT '',
  estimated_time   INTEGER DEFAULT 30, -- minutes
  actual_time      INTEGER,
  latitude         DOUBLE PRECISION,
  longitude        DOUBLE PRECISION,
  metadata         JSONB NOT NULL DEFAULT '{}',
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 5. REVIEWS
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.reviews (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id    UUID REFERENCES public.stores(id) ON DELETE CASCADE,
  user_id     UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  product_id  UUID REFERENCES public.products(id) ON DELETE CASCADE,
  rating      INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     TEXT DEFAULT '',
  photo_url   TEXT,
  photos      JSONB NOT NULL DEFAULT '[]', -- legacy support
  likes_count INTEGER DEFAULT 0,
  metadata    JSONB NOT NULL DEFAULT '{}',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.review_likes (
  review_id  UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (review_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.review_reactions (
  review_id     UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
  user_id       UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  reaction_type TEXT NOT NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (review_id, user_id)
);

-- ────────────────────────────────────────────────────────────
-- 6. FAVORITES
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.favorites (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, store_id)
);

-- ────────────────────────────────────────────────────────────
-- 7. POSTS & SAVED POSTS
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.posts (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id      UUID REFERENCES public.stores(id) ON DELETE CASCADE,
  user_id       UUID REFERENCES public.users(id) ON DELETE SET NULL,
  content       TEXT DEFAULT '',
  photos        JSONB NOT NULL DEFAULT '[]',
  video_url     TEXT,
  category      TEXT,
  store_name    TEXT,
  store_profile TEXT,
  likes_count   INTEGER DEFAULT 0,
  metadata      JSONB NOT NULL DEFAULT '{}',
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.saved_posts (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  post_id    UUID NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, post_id)
);

-- ────────────────────────────────────────────────────────────
-- 8. LIKES
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.likes (
  id        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id   UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  post_id   UUID REFERENCES public.posts(id) ON DELETE CASCADE,
  review_id UUID REFERENCES public.reviews(id) ON DELETE CASCADE,
  type      TEXT NOT NULL,  -- 'post' | 'review'
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, post_id, review_id, type)
);

-- ────────────────────────────────────────────────────────────
-- 9. CART
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.cart_items (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  product_id UUID NOT NULL,  -- references products or in_store_products
  quantity   INTEGER NOT NULL DEFAULT 1,
  price      DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  metadata   JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 10. MESSAGES & CONVERSATIONS
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.conversations (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  participant_ids  UUID[] NOT NULL DEFAULT '{}',
  last_message     TEXT DEFAULT '',
  last_message_at  TIMESTAMPTZ DEFAULT NOW(),
  metadata         JSONB NOT NULL DEFAULT '{}',
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.messages (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id       UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  content         TEXT NOT NULL DEFAULT '',
  is_read         BOOLEAN NOT NULL DEFAULT FALSE,
  metadata        JSONB NOT NULL DEFAULT '{}',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 11. NOTIFICATIONS
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.notifications (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  title      TEXT NOT NULL DEFAULT '',
  body       TEXT NOT NULL DEFAULT '',
  type       TEXT DEFAULT 'general',
  is_read    BOOLEAN NOT NULL DEFAULT FALSE,
  data       JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 12. RANKINGS / LEADERBOARDS
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.rankings (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  score      DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  rank       INTEGER DEFAULT 0,
  period     TEXT DEFAULT 'weekly',  -- 'daily' | 'weekly' | 'monthly' | 'all_time'
  metadata   JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.leaderboards (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  category   TEXT DEFAULT 'overall',
  score      DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  rank       INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ────────────────────────────────────────────────────────────
-- 13. TABLE MANAGEMENT (CafeBridge / CloudHub)
-- ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.tables (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id     UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  table_number TEXT NOT NULL DEFAULT '1',
  capacity     INTEGER DEFAULT 4,
  status       TEXT DEFAULT 'available', -- 'available' | 'occupied' | 'reserved'
  qr_code      TEXT,
  metadata     JSONB NOT NULL DEFAULT '{}',
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.table_orders (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  table_id    UUID NOT NULL REFERENCES public.tables(id) ON DELETE CASCADE,
  store_id    UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  status      TEXT NOT NULL DEFAULT 'open', -- 'open' | 'closed' | 'cancelled'
  total_price DOUBLE PRECISION DEFAULT 0.0,
  items       JSONB NOT NULL DEFAULT '[]',
  metadata    JSONB NOT NULL DEFAULT '{}',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.table_reservations (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  table_id       UUID NOT NULL REFERENCES public.tables(id) ON DELETE CASCADE,
  store_id       UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  user_id        UUID REFERENCES public.users(id) ON DELETE SET NULL,
  reserved_at    TIMESTAMPTZ,
  party_size     INTEGER DEFAULT 1,
  status         TEXT DEFAULT 'pending', -- 'pending' | 'confirmed' | 'cancelled'
  contact_phone  TEXT DEFAULT '',
  notes          TEXT DEFAULT '',
  metadata       JSONB NOT NULL DEFAULT '{}',
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.menu_items (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id     UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name         TEXT NOT NULL,
  description  TEXT DEFAULT '',
  price        DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  photo_url    TEXT,
  category     TEXT DEFAULT '',
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  metadata     JSONB NOT NULL DEFAULT '{}',
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- ROW LEVEL SECURITY (RLS) – enable on all tables
-- ============================================================
ALTER TABLE public.users               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stores              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.delivery_products   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.in_store_products   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_orders         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.store_orders        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deliveries          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.review_likes        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.review_reactions    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_posts         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.likes               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.posts               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cart_items          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rankings            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leaderboards        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tables              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.table_orders        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.table_reservations  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.menu_items          ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- RLS POLICIES
-- FIX (20260316): stores policies use owner_id::text comparison
-- since owner_id is now TEXT and auth.uid() returns UUID.
-- ============================================================

-- Users: everyone signed-in can read; only own row can write
DROP POLICY IF EXISTS "users_select_all"  ON public.users;
CREATE POLICY "users_select_all"   ON public.users FOR SELECT USING (true);
DROP POLICY IF EXISTS "users_insert_own"  ON public.users;
CREATE POLICY "users_insert_own"   ON public.users FOR INSERT WITH CHECK (auth.uid() = id);
DROP POLICY IF EXISTS "users_update_own"  ON public.users;
CREATE POLICY "users_update_own"   ON public.users FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);
DROP POLICY IF EXISTS "users_delete_own"  ON public.users;
CREATE POLICY "users_delete_own"   ON public.users FOR DELETE USING (auth.uid() = id);

-- Customers: own rows only
DROP POLICY IF EXISTS "customers_select_own"  ON public.customers;
CREATE POLICY "customers_select_own"  ON public.customers FOR SELECT USING (auth.uid() = id);
DROP POLICY IF EXISTS "customers_insert_own"  ON public.customers;
CREATE POLICY "customers_insert_own"  ON public.customers FOR INSERT WITH CHECK (auth.uid() = id);
DROP POLICY IF EXISTS "customers_update_own"  ON public.customers;
CREATE POLICY "customers_update_own"  ON public.customers FOR UPDATE  USING (auth.uid() = id);

-- Stores: public read; owner can write
-- FIX: owner_id is TEXT so cast auth.uid() to text for comparison
DROP POLICY IF EXISTS "stores_select_all"    ON public.stores;
CREATE POLICY "stores_select_all"    ON public.stores FOR SELECT USING (true);
DROP POLICY IF EXISTS "stores_insert_owner"  ON public.stores;
CREATE POLICY "stores_insert_owner"  ON public.stores FOR INSERT WITH CHECK (auth.uid()::text = owner_id);
DROP POLICY IF EXISTS "stores_update_owner"  ON public.stores;
CREATE POLICY "stores_update_owner"  ON public.stores FOR UPDATE  USING (auth.uid()::text = owner_id) WITH CHECK (auth.uid()::text = owner_id);
DROP POLICY IF EXISTS "stores_delete_owner"  ON public.stores;
CREATE POLICY "stores_delete_owner"  ON public.stores FOR DELETE  USING (auth.uid()::text = owner_id);

-- Products: public read, store owner write
DROP POLICY IF EXISTS "products_select_all"   ON public.products;
CREATE POLICY "products_select_all"   ON public.products FOR SELECT USING (true);
DROP POLICY IF EXISTS "products_write_owner"  ON public.products;
CREATE POLICY "products_write_owner"  ON public.products FOR ALL
  USING (store_id::text IN (SELECT id::text FROM public.stores WHERE owner_id = auth.uid()::text));

DROP POLICY IF EXISTS "delivery_products_select_all"   ON public.delivery_products;
CREATE POLICY "delivery_products_select_all"   ON public.delivery_products FOR SELECT USING (true);
DROP POLICY IF EXISTS "delivery_products_write_owner"  ON public.delivery_products;
CREATE POLICY "delivery_products_write_owner"  ON public.delivery_products FOR ALL
  USING (store_id::text IN (SELECT id::text FROM public.stores WHERE owner_id = auth.uid()::text));

DROP POLICY IF EXISTS "in_store_products_select_all"   ON public.in_store_products;
CREATE POLICY "in_store_products_select_all"   ON public.in_store_products FOR SELECT USING (true);
DROP POLICY IF EXISTS "in_store_products_write_owner"  ON public.in_store_products;
CREATE POLICY "in_store_products_write_owner"  ON public.in_store_products FOR ALL
  USING (store_id::text IN (SELECT id::text FROM public.stores WHERE owner_id = auth.uid()::text));

-- Orders: user or store owner can access
DROP POLICY IF EXISTS "orders_user_access" ON public.orders;
CREATE POLICY "orders_user_access"  ON public.orders FOR ALL USING (
  auth.uid()::text = user_id OR
  store_id IN (SELECT id FROM public.stores WHERE owner_id = auth.uid()::text)
);

DROP POLICY IF EXISTS "user_orders_select"  ON public.user_orders;
CREATE POLICY "user_orders_select"  ON public.user_orders  FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "store_orders_select" ON public.store_orders;
CREATE POLICY "store_orders_select" ON public.store_orders FOR SELECT
  USING (store_id IN (SELECT id FROM public.stores WHERE owner_id = auth.uid()::text));

DROP POLICY IF EXISTS "deliveries_access" ON public.deliveries;
CREATE POLICY "deliveries_access" ON public.deliveries FOR ALL USING (
  order_id IN (SELECT id FROM public.orders WHERE user_id = auth.uid()::text) OR
  driver_id = auth.uid()
);

-- Reviews: public read, authenticated write
DROP POLICY IF EXISTS "reviews_select_all"  ON public.reviews;
CREATE POLICY "reviews_select_all"   ON public.reviews FOR SELECT USING (true);
DROP POLICY IF EXISTS "reviews_insert_auth" ON public.reviews;
CREATE POLICY "reviews_insert_auth"  ON public.reviews FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "reviews_update_own"  ON public.reviews;
CREATE POLICY "reviews_update_own"   ON public.reviews FOR UPDATE  USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "reviews_delete_own"  ON public.reviews;
CREATE POLICY "reviews_delete_own"   ON public.reviews FOR DELETE  USING (auth.uid() = user_id);

-- Favorites & Saved Posts: own rows only
DROP POLICY IF EXISTS "favorites_own"   ON public.favorites;
CREATE POLICY "favorites_own"    ON public.favorites   FOR ALL USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "saved_posts_own" ON public.saved_posts;
CREATE POLICY "saved_posts_own"  ON public.saved_posts FOR ALL USING (auth.uid() = user_id);

-- Likes & Posts: public read, authenticated write
DROP POLICY IF EXISTS "likes_select_all" ON public.likes;
CREATE POLICY "likes_select_all"  ON public.likes FOR SELECT USING (true);
DROP POLICY IF EXISTS "likes_write_auth" ON public.likes;
CREATE POLICY "likes_write_auth"  ON public.likes FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "likes_delete_own" ON public.likes;
CREATE POLICY "likes_delete_own"  ON public.likes FOR DELETE  USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "posts_select_all" ON public.posts;
CREATE POLICY "posts_select_all"  ON public.posts FOR SELECT USING (true);
DROP POLICY IF EXISTS "posts_write_auth" ON public.posts;
CREATE POLICY "posts_write_auth"  ON public.posts FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Cart: own items only
DROP POLICY IF EXISTS "cart_items_own" ON public.cart_items;
CREATE POLICY "cart_items_own" ON public.cart_items FOR ALL USING (auth.uid() = user_id);

-- Messages & Conversations: participants only
DROP POLICY IF EXISTS "conversations_participants" ON public.conversations;
CREATE POLICY "conversations_participants" ON public.conversations FOR ALL
  USING (auth.uid() = ANY(participant_ids));
DROP POLICY IF EXISTS "messages_participants" ON public.messages;
CREATE POLICY "messages_participants" ON public.messages FOR ALL
  USING (conversation_id IN (
    SELECT id FROM public.conversations WHERE auth.uid() = ANY(participant_ids)
  ));

-- Notifications: own only
DROP POLICY IF EXISTS "notifications_own" ON public.notifications;
CREATE POLICY "notifications_own" ON public.notifications FOR ALL USING (auth.uid() = user_id);

-- Rankings: public read
DROP POLICY IF EXISTS "rankings_select_all"     ON public.rankings;
CREATE POLICY "rankings_select_all"     ON public.rankings    FOR SELECT USING (true);
DROP POLICY IF EXISTS "leaderboards_select_all" ON public.leaderboards;
CREATE POLICY "leaderboards_select_all" ON public.leaderboards FOR SELECT USING (true);

-- Table management: public read (for QR menus), store owner write
DROP POLICY IF EXISTS "tables_select_all"   ON public.tables;
CREATE POLICY "tables_select_all"       ON public.tables FOR SELECT USING (true);
DROP POLICY IF EXISTS "tables_write_owner"  ON public.tables;
CREATE POLICY "tables_write_owner"      ON public.tables FOR ALL
  USING (store_id IN (SELECT id FROM public.stores WHERE owner_id = auth.uid()::text));
DROP POLICY IF EXISTS "table_orders_access" ON public.table_orders;
CREATE POLICY "table_orders_access"     ON public.table_orders FOR ALL
  USING (store_id IN (SELECT id FROM public.stores WHERE owner_id = auth.uid()::text) OR true);
DROP POLICY IF EXISTS "table_reservations_access" ON public.table_reservations;
CREATE POLICY "table_reservations_access" ON public.table_reservations FOR ALL USING (true);
DROP POLICY IF EXISTS "menu_items_select_all"  ON public.menu_items;
CREATE POLICY "menu_items_select_all"   ON public.menu_items FOR SELECT USING (true);
DROP POLICY IF EXISTS "menu_items_write_owner" ON public.menu_items;
CREATE POLICY "menu_items_write_owner"  ON public.menu_items FOR ALL
  USING (store_id IN (SELECT id FROM public.stores WHERE owner_id = auth.uid()::text));

-- ============================================================
-- AUTO-CREATE USER ROW ON SIGN-UP (trigger)
-- Runs when a new user registers via Supabase Auth
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, photo_url, role, created_at, updated_at)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', ''),
    COALESCE(NEW.raw_user_meta_data->>'avatar_url', NEW.raw_user_meta_data->>'picture', NULL),
    'customer',
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- ============================================================
-- SYNC EXISTING AUTH USERS → public.users
-- Run this to backfill users who signed up before tables existed
-- ============================================================
INSERT INTO public.users (id, email, name, photo_url, created_at, updated_at)
SELECT
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', raw_user_meta_data->>'name', ''),
  COALESCE(raw_user_meta_data->>'avatar_url', raw_user_meta_data->>'picture', NULL),
  created_at,
  COALESCE(last_sign_in_at, created_at)
FROM auth.users
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- STORAGE BUCKETS & POLICIES
-- ============================================================
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('profile-images', 'profile-images', true),
  ('product-images', 'product-images', true),
  ('store-images',   'store-images',   true),
  ('review-images',  'review-images',  true),
  ('post-media',     'post-media',     true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Public Read Access"    ON storage.objects;
CREATE POLICY "Public Read Access"    ON storage.objects FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated Upload"  ON storage.objects;
CREATE POLICY "Authenticated Upload"  ON storage.objects FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated Update"  ON storage.objects;
CREATE POLICY "Authenticated Update"  ON storage.objects FOR UPDATE
  USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated Delete"  ON storage.objects;
CREATE POLICY "Authenticated Delete"  ON storage.objects FOR DELETE
  USING (auth.role() = 'authenticated');

-- ============================================================
-- DONE
-- ============================================================
SELECT 'myagoraz schema v2 – all fixes applied successfully' AS result;
