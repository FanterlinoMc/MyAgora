-- Create "post-media" bucket if not exists
INSERT INTO storage.buckets (id, name, public) 
VALUES ('post-media', 'post-media', true) 
ON CONFLICT (id) DO NOTHING;

-- Add RLS policies for the post-media bucket
CREATE POLICY "Allow public read access for posts" 
  ON storage.objects FOR SELECT 
  USING ( bucket_id = 'post-media' );

CREATE POLICY "Allow authenticated users to upload posts" 
  ON storage.objects FOR INSERT 
  WITH CHECK ( bucket_id = 'post-media' AND auth.role() = 'authenticated' );

CREATE POLICY "Allow authenticated users to update their own posts" 
  ON storage.objects FOR UPDATE 
  USING ( bucket_id = 'post-media' AND auth.uid() = owner );

CREATE POLICY "Allow authenticated users to delete their own posts" 
  ON storage.objects FOR DELETE 
  USING ( bucket_id = 'post-media' AND auth.uid() = owner );
