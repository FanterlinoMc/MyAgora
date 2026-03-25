-- Add missing columns to the posts table
ALTER TABLE public.posts ADD COLUMN IF NOT EXISTS category TEXT;
ALTER TABLE public.posts ADD COLUMN IF NOT EXISTS store_name TEXT;
ALTER TABLE public.posts ADD COLUMN IF NOT EXISTS store_profile TEXT;

-- Update video_url to match Flutter model (which uses snake_case 'video_url')
-- The current table has 'video_url' already as defined in init schema:
-- video_url     TEXT,
-- category      TEXT,
-- store_name    TEXT,
-- store_profile TEXT,
-- BUT the PGRST204 error means the database doesn't actually have these columns.
-- This usually happens if the schema was created *before* these columns were added to the init_schema.sql,
-- or if the table was partially created/modified manually.

-- We also make sure the `user_id` type is compatible if it's currently UUID but Firebase passes TEXT.
-- In init_schema.sql `user_id` is defined as UUID. But `auth.uid()` might return a standard UUID nowadays.
-- Given the error specifically mentions `category`, let's just make sure all expected columns exist.

DO $$ 
BEGIN
    -- Ensure column 'category' exists
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='posts' AND column_name='category') THEN
        ALTER TABLE public.posts ADD COLUMN category TEXT DEFAULT '';
    END IF;

    -- Ensure column 'store_name' exists
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='posts' AND column_name='store_name') THEN
        ALTER TABLE public.posts ADD COLUMN store_name TEXT DEFAULT '';
    END IF;

    -- Ensure column 'store_profile' exists
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='posts' AND column_name='store_profile') THEN
        ALTER TABLE public.posts ADD COLUMN store_profile TEXT DEFAULT '';
    END IF;

    -- Ensure column 'likes_count' exists
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='posts' AND column_name='likes_count') THEN
        ALTER TABLE public.posts ADD COLUMN likes_count INTEGER DEFAULT 0;
    END IF;

    -- Ensure column 'video_url' exists
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='posts' AND column_name='video_url') THEN
        ALTER TABLE public.posts ADD COLUMN video_url TEXT;
    END IF;

    -- In previous setup user_id might be missing or wrongly typed. 
    -- We assume it's correct for now since the error only complained about 'category' first.
END $$;

-- Optional: Refresh PostgREST schema cache
NOTIFY pgrst, 'reload schema';
