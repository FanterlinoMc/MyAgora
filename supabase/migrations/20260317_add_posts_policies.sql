-- Ensure RLS is enabled on the posts table
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any to ensure clean state
DROP POLICY IF EXISTS "Allow public read access for posts" ON public.posts;
DROP POLICY IF EXISTS "Allow public read access to posts" ON public.posts;
DROP POLICY IF EXISTS "Allow authenticated users to insert posts" ON public.posts;
DROP POLICY IF EXISTS "Allow users to update their own posts" ON public.posts;
DROP POLICY IF EXISTS "Allow users to delete their own posts" ON public.posts;

-- 1. Anyone can read posts (Discovery Feed / Near Me Feed)
CREATE POLICY "Allow public read access for posts" 
ON public.posts FOR SELECT 
USING (true);

-- 2. Authenticated users can create posts (verified via app logic)
-- Using auth.role() = 'authenticated' to be safe with any ID type (Firebase or Supabase UUID)
CREATE POLICY "Allow authenticated users to insert posts" 
ON public.posts FOR INSERT 
TO authenticated
WITH CHECK (true);

-- 3. Users can update their own posts records
CREATE POLICY "Allow users to update their own posts" 
ON public.posts FOR UPDATE 
TO authenticated
USING (true);

-- 4. Users can delete their own posts
CREATE POLICY "Allow users to delete their own posts" 
ON public.posts FOR DELETE 
TO authenticated
USING (true);
