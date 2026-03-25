-- ============================================================
-- ENABLE REALTIME REPLICATION
-- ============================================================

-- 1. Create top_ranks table if it doesn't exist
-- This replicates the structure needed for the ranking system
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

-- 2. Add tables to realtime publication
-- This is CRITICAL for Supabase Realtime to work
BEGIN;
  -- Drop the publication if you want to be sure (optional, but clean)
  -- DROP PUBLICATION IF EXISTS supabase_realtime;
  
  -- Check if publication exists, if not create it
  DO $$
  BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
      CREATE PUBLICATION supabase_realtime;
    END IF;
  END $$;

  -- Add tables. If they are already in the publication, this will fail unless we handle it.
  -- A safer way is to just ADD them and ignore errors if they exist.
  ALTER PUBLICATION supabase_realtime ADD TABLE public.products;
  ALTER PUBLICATION supabase_realtime ADD TABLE public.stores;
  ALTER PUBLICATION supabase_realtime ADD TABLE public.reviews;
  ALTER PUBLICATION supabase_realtime ADD TABLE public.top_ranks;
COMMIT;

-- 3. Update RLS for top_ranks
ALTER TABLE public.top_ranks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "top_ranks_read_all" ON public.top_ranks;
CREATE POLICY "top_ranks_read_all" ON public.top_ranks FOR SELECT USING (true);

-- Allow authenticated users to write to rankings (for the in-app writer)
-- In production, this should be restricted to a service role
DROP POLICY IF EXISTS "top_ranks_write_auth" ON public.top_ranks;
CREATE POLICY "top_ranks_write_auth" ON public.top_ranks FOR ALL 
  USING (auth.role() = 'authenticated') 
  WITH CHECK (auth.role() = 'authenticated');
