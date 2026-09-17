-- ============================================================================
-- 20260917_delete_test_store_great_day.sql
--
-- CTO ruling 2026-09-17 (vault: App Scope - verified against code, §5):
-- delete "Great day", the one live store stored under the category `General`,
-- before `General`, `Electronic`, `Grocery` and `Restaurants` leave the code
-- (M-49, "Fourteen Is the List").
--
-- Read on 2026-09-17 with the public key: 0 products, 0 reviews, ranking score
-- 0, description "Store located in Cairo", hours "9:00"; created 2026-09-12;
-- its owner owns no other store.
--
-- Safety: the opening block stops the whole file, changing nothing, if the
-- store is not the one described above, or if anything a real shop would have
-- (products, orders, reviews, posts, café tables) now exists.
--
-- What the delete takes with it: every table that references stores(id) with
-- ON DELETE CASCADE (rank rows, snapshots, follows, favourites, products,
-- posts, reviews, tables, menu items, cart lines). Tables with ON DELETE SET
-- NULL (orders, store_orders) keep their rows with the store link cleared;
-- the opening check requires there to be none.
--
-- Run it once in the Supabase SQL editor. It is one transaction.
-- ============================================================================

BEGIN;

DO $$
DECLARE
  v_id    CONSTANT uuid := '14d5a865-230b-43da-8da7-68b08ed60534';
  v_store public.stores%ROWTYPE;
  v_n     bigint;
BEGIN
  SELECT * INTO v_store FROM public.stores WHERE id = v_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Stopped: store % no longer exists; nothing to delete.', v_id;
  END IF;
  IF btrim(v_store.business_name) <> 'Great day' OR btrim(COALESCE(v_store.category, '')) <> 'General' THEN
    RAISE EXCEPTION 'Stopped: store % is now "%" in "%", not the test store "Great day" in "General".',
      v_id, v_store.business_name, v_store.category;
  END IF;

  SELECT count(*) INTO v_n FROM public.products WHERE store_id = v_id;
  IF v_n > 0 THEN RAISE EXCEPTION 'Stopped: the store now has % product(s).', v_n; END IF;

  SELECT count(*) INTO v_n FROM public.orders WHERE store_id = v_id;
  IF v_n > 0 THEN RAISE EXCEPTION 'Stopped: the store now has % order(s).', v_n; END IF;

  SELECT count(*) INTO v_n FROM public.reviews WHERE store_id = v_id;
  IF v_n > 0 THEN RAISE EXCEPTION 'Stopped: the store now has % review(s).', v_n; END IF;

  SELECT count(*) INTO v_n FROM public.posts WHERE store_id = v_id;
  IF v_n > 0 THEN RAISE EXCEPTION 'Stopped: the store now has % post(s).', v_n; END IF;

  SELECT count(*) INTO v_n FROM public.tables WHERE store_id = v_id;
  IF v_n > 0 THEN RAISE EXCEPTION 'Stopped: the store now has % café table(s).', v_n; END IF;
END $$;

DELETE FROM public.stores WHERE id = '14d5a865-230b-43da-8da7-68b08ed60534';

-- Optional, decide before running. The owner account owns no other store, so
-- after the delete it is still a store owner with no store and the app will
-- send it to store setup at its next sign-in. To make it a shopper again,
-- remove the two dashes from the next statement:
-- UPDATE public.user_roles SET role = 'customer' WHERE user_id = 'fc691586-e8dc-4796-ad22-7d0ee1251402' AND role = 'store_owner';

COMMIT;

-- ── Read-only checks, after running ────────────────────────────────────────
-- 1. Gone:                select count(*) from public.stores where id = '14d5a865-230b-43da-8da7-68b08ed60534';   -- expect 0
-- 2. Rank rows gone:      select count(*) from public.top_ranks where store_id = '14d5a865-230b-43da-8da7-68b08ed60534'; -- expect 0
-- 3. No store left in the four removed categories:
--    select business_name, category from public.stores
--    where category ~* '(^|,)\s*(general|electronic|grocery|restaurants)\s*(,|$)';                          -- expect 0 rows
