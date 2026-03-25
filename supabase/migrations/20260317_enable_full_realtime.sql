-- ============================================================
-- ENABLE REALTIME REPLICATION FOR ALL TABLES
-- ============================================================

BEGIN;
  -- Ensure the publication exists
  DO $$
  BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
      CREATE PUBLICATION supabase_realtime;
    END IF;
  END $$;

  -- Function to safely add a table to the publication
  -- This avoids errors if the table is already part of the publication
  -- or if the table does not exist in the schema yet.
  CREATE OR REPLACE FUNCTION add_table_to_realtime(target_table TEXT)
  RETURNS VOID AS $$
  BEGIN
    -- Check if table exists in public schema
    IF EXISTS (
      SELECT 1 
      FROM information_schema.tables 
      WHERE table_schema = 'public' 
      AND table_name = target_table
    ) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE %I', target_table);
    END IF;
  EXCEPTION 
    WHEN duplicate_object THEN
      -- Table is already in the publication, ignore
      NULL;
    WHEN others THEN
      -- Ignore other errors (like undefined_table if check failed)
      NULL;
  END;
  $$ LANGUAGE plpgsql;

  -- Add all tables to the publication
  SELECT add_table_to_realtime('users');
  SELECT add_table_to_realtime('customers');
  SELECT add_table_to_realtime('stores');
  SELECT add_table_to_realtime('products');
  SELECT add_table_to_realtime('delivery_products');
  SELECT add_table_to_realtime('in_store_products');
  SELECT add_table_to_realtime('orders');
  SELECT add_table_to_realtime('user_orders');
  SELECT add_table_to_realtime('store_orders');
  SELECT add_table_to_realtime('deliveries');
  SELECT add_table_to_realtime('reviews');
  SELECT add_table_to_realtime('review_likes');
  SELECT add_table_to_realtime('review_reactions');
  SELECT add_table_to_realtime('favorites');
  SELECT add_table_to_realtime('posts');
  SELECT add_table_to_realtime('saved_posts');
  SELECT add_table_to_realtime('likes');
  SELECT add_table_to_realtime('cart_items');
  SELECT add_table_to_realtime('conversations');
  SELECT add_table_to_realtime('messages');
  SELECT add_table_to_realtime('notifications');
  SELECT add_table_to_realtime('rankings');
  SELECT add_table_to_realtime('leaderboards');
  SELECT add_table_to_realtime('tables');
  SELECT add_table_to_realtime('table_orders');
  SELECT add_table_to_realtime('table_reservations');
  SELECT add_table_to_realtime('menu_items');
  SELECT add_table_to_realtime('top_ranks');

  -- Cleanup the helper function
  DROP FUNCTION IF EXISTS add_table_to_realtime(TEXT);
COMMIT;
