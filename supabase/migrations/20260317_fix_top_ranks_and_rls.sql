-- ============================================================
-- FIX: Create Missing top_ranks Table & Add Missing RLS Policies
-- ADD: Trigger to update store ratings/counts automatically
-- ============================================================

-- 1. Create top_ranks table if it doesn't exist
CREATE TABLE IF NOT EXISTS public.top_ranks (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id          UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  category          TEXT NOT NULL DEFAULT 'All',
  store_category    TEXT DEFAULT 'All',
  store_name        TEXT DEFAULT 'Unknown Store',
  photo_url         TEXT,
  ranking_score     DOUBLE PRECISION DEFAULT 0.0,
  average_rating    DOUBLE PRECISION DEFAULT 0.0,
  review_count      INTEGER DEFAULT 0,
  helpful_count     INTEGER DEFAULT 0,
  reviews_last_30_days INTEGER DEFAULT 0,
  rank              INTEGER DEFAULT 0,
  last_rank         INTEGER DEFAULT 0,
  rank_updated_at   TIMESTAMPTZ DEFAULT NOW(),
  updated_at        TIMESTAMPTZ DEFAULT NOW(),
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(store_id, category)
);

-- 2. Enable RLS and add policies for top_ranks
ALTER TABLE public.top_ranks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "top_ranks_read_all" ON public.top_ranks;
CREATE POLICY "top_ranks_read_all" ON public.top_ranks FOR SELECT USING (true);

DROP POLICY IF EXISTS "top_ranks_write_auth" ON public.top_ranks;
CREATE POLICY "top_ranks_write_auth" ON public.top_ranks FOR ALL 
  USING (auth.role() = 'authenticated') 
  WITH CHECK (auth.role() = 'authenticated');

-- 3. Ensure review_reactions table exists and has RLS policies
CREATE TABLE IF NOT EXISTS public.review_reactions (
  review_id     UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
  user_id       UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  reaction_type TEXT NOT NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (review_id, user_id)
);

ALTER TABLE public.review_reactions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "review_reactions_select_all" ON public.review_reactions;
CREATE POLICY "review_reactions_select_all" ON public.review_reactions FOR SELECT USING (true);

DROP POLICY IF EXISTS "review_reactions_auth_upsert" ON public.review_reactions;
CREATE POLICY "review_reactions_auth_upsert" ON public.review_reactions FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 4. Ensure review_likes table exists and has RLS policies
CREATE TABLE IF NOT EXISTS public.review_likes (
  review_id  UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (review_id, user_id)
);

ALTER TABLE public.review_likes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "review_likes_select_all" ON public.review_likes;
CREATE POLICY "review_likes_select_all" ON public.review_likes FOR SELECT USING (true);

DROP POLICY IF EXISTS "review_likes_auth_upsert" ON public.review_likes;
CREATE POLICY "review_likes_auth_upsert" ON public.review_likes FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 5. AUTOMATIC STORE RATING UPDATES (Trigger)
-- This ensures that when a review is added/updated/deleted, the store's rating is updated
CREATE OR REPLACE FUNCTION public.update_store_stats()
RETURNS TRIGGER AS $$
BEGIN
  IF (TG_OP = 'INSERT' OR TG_OP = 'UPDATE') THEN
    UPDATE public.stores
    SET 
      rating = (SELECT COALESCE(AVG(rating), 0) FROM public.reviews WHERE store_id = NEW.store_id),
      review_count = (SELECT COUNT(*) FROM public.reviews WHERE store_id = NEW.store_id),
      updated_at = NOW()
    WHERE id = NEW.store_id;
  ELSIF (TG_OP = 'DELETE') THEN
    UPDATE public.stores
    SET 
      rating = (SELECT COALESCE(AVG(rating), 0) FROM public.reviews WHERE store_id = OLD.store_id),
      review_count = (SELECT COUNT(*) FROM public.reviews WHERE store_id = OLD.store_id),
      updated_at = NOW()
    WHERE id = OLD.store_id;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS tr_update_store_stats ON public.reviews;
CREATE TRIGGER tr_update_store_stats
AFTER INSERT OR UPDATE OR DELETE ON public.reviews
FOR EACH ROW EXECUTE PROCEDURE public.update_store_stats();

-- 6. Ensure publication exists and add tables
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    CREATE PUBLICATION supabase_realtime;
  END IF;
END $$;

-- SAFELY add tables to publication
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.top_ranks;
EXCEPTION WHEN others THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.review_reactions;
EXCEPTION WHEN others THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.review_likes;
EXCEPTION WHEN others THEN NULL;
END $$;

-- Refresh schema cache
NOTIFY pgrst, 'reload schema';
