-- ============================================================
-- CAFE MENU ITEMS: one availability flag with a reason, four groups,
-- and priced options (size / milk / addon)
-- ============================================================
-- Cafe suite Phase 0, file 2 of 4. APPLY ORDER:
--   1. 20260920_cafe_rounds.sql
--   2. 20260920_cafe_item_options.sql             <- this file
--   3. 20260920_pos_submit_order_rounds.sql       (needs 1 and 2)
--   4. 20260920_cafe_shop_and_table_settings.sql  (best after 3)
--
-- Independent of file 1. It must come BEFORE file 3, because file 3's
-- `pos_submit_order` prices a line's options from `public.product_options`
-- and refers to that table directly. Applying file 3 without this one leaves
-- every cafe order failing with `pos_order_internal_failure` (SQLSTATE 42P01).
--
-- ── While this file is unapplied ────────────────────────────────────────────
--
-- Nothing changes and nothing breaks; the cafe suite simply cannot be built.
-- Specifically:
--   * #menu-manager cannot say "Off since 11:04 - beans ran out": there is no
--     `off_since` and no `off_reason`, so the off-strip (SPEC 5F, the screen's
--     whole argument) has nothing to render but a name.
--   * Stock 0 and Off stay two different states, so SPEC 12.4 fails.
--   * #menu-item's three option kinds have nowhere to live, so a line can
--     carry a customisation but never a price-on-top, and SPEC 6.1's
--     `tab total = SUM (unitPrice + SUM priceOnTop) x qty` reduces to
--     `SUM unitPrice x qty` - which is exactly today's behaviour.
--   * Item groups stay bound to the free-text `products.category` instead of
--     the four `stores."productType0..3"` slots (SPEC 6: "Exactly four names,
--     first required. No dynamic group creation").
--
-- ── Correction to the Phase 0 survey ────────────────────────────────────────
--
-- The survey said `is_available` "exists on products/in_store_products and
-- nothing reads it". It IS read:
--   lib/services/supabase/database/repositories/cart_repository.dart:260
--     product['is_active'] != false && product['is_available'] != false
--     && availableStock > 0
-- in commerce's cart reconciliation. That is why the stock-implies-off rule
-- below is scoped to `product_type = 'IN_STORE'` and never touches a delivery
-- product: `products.stock_count` is a non-null DEFAULT 0 and much of the
-- delivery catalogue sits at 0 while still being sold (CLAUDE.md, "Money and
-- stock"). A blanket rule would take that catalogue off sale.
--
-- ── What this file does ─────────────────────────────────────────────────────
--
-- 1. products (+ both mirrors) gain `off_since`, `off_reason`, `group_index`.
-- 2. A BEFORE INSERT OR UPDATE trigger on products makes `is_available` the
--    real, single flag (SPEC 6, SPEC 12.4):
--      * IN_STORE item with GREATEST(stock_count, quantity) = 0
--          -> is_available is forced FALSE. Stock 0 IS Off, not a second flag.
--      * is_available becomes / stays FALSE
--          -> off_since is stamped once and kept; off_reason is trimmed to
--             NULL when blank.
--      * is_available TRUE -> off_since and off_reason are cleared.
--    Consequence the clients must know: to put a sold-out item back, send a
--    stock greater than 0 IN THE SAME PATCH as is_available = true. Sending
--    is_available = true alone on a zero-stock IN_STORE item is a no-op, by
--    design - that is the spec's "same switch, never a second one".
-- 3. A one-time repair marks every IN_STORE product that is already at zero
--    stock as off, and reports how many. Reversible: give it stock.
-- 4. A second AFTER trigger copies the three new columns onto the two mirror
--    tables, because `sync_product_mirror_from_products` (20260321) writes an
--    explicit column list and this file does not rewrite that 250-line
--    function. The trigger name starts `tr_sync_product_mirror_zz_` ON
--    PURPOSE: same-timing triggers fire in NAME order, and it must run after
--    `tr_sync_product_mirror_from_products` has created the mirror row. Do not
--    rename it without checking that.
-- 5. `public.product_options` holds the option definitions, with RLS, and two
--    triggers that keep exactly one default per kind.
-- 6. `group_index` is backfilled from `products.category` where it already
--    matches one of the store's four `productType` slots.
--
-- Money: this file alone changes no price. It only creates the place a
-- price-on-top can be stored. File 3 is what starts charging for one.
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, guarded constraints, CREATE ... IF NOT
-- EXISTS / OR REPLACE, DROP TRIGGER / POLICY IF EXISTS before CREATE. The
-- one-time repair is a no-op on a second run.
-- ============================================================

BEGIN;

-- ── 1. Opening guard: columns ───────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('products', 'id'), ('products', 'store_id'), ('products', 'name'),
      ('products', 'price'), ('products', 'category'),
      ('products', 'product_type'), ('products', 'quantity'),
      ('products', 'stock_count'), ('products', 'is_available'),
      ('products', 'is_active'),
      ('in_store_products', 'id'), ('delivery_products', 'id'),
      ('stores', 'id'), ('stores', 'owner_id'),
      ('stores', 'productType0'), ('stores', 'productType1'),
      ('stores', 'productType2'), ('stores', 'productType3')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'cafe_item_options aborted: missing column(s): %', v_missing
      USING HINT = 'The productType0-3 columns are quoted camel case (20260315_add_missing_columns.sql). Nothing was changed.';
  END IF;
END $$;

-- ── 2. Opening guard: the mirror trigger we sort after still exists ─────────

DO $$
DECLARE
  v_kind "char";
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid = 'public.products'::regclass
      AND t.tgname = 'tr_sync_product_mirror_from_products'
      AND NOT t.tgisinternal
  ) THEN
    RAISE NOTICE 'tr_sync_product_mirror_from_products is missing on public.products: the mirrors are not being kept in sync at all, and the new columns will only ever be right on public.products.';
  END IF;

  SELECT c.relkind INTO v_kind
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'product_options';

  IF v_kind IS NOT NULL AND v_kind <> 'r' THEN
    RAISE EXCEPTION 'cafe_item_options aborted: public.product_options exists and is not an ordinary table. Nothing was changed.';
  END IF;
END $$;

-- ── 3. The three new item columns, on products and both mirrors ─────────────

ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS off_since   TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS off_reason  TEXT,
  ADD COLUMN IF NOT EXISTS group_index SMALLINT;

ALTER TABLE public.in_store_products
  ADD COLUMN IF NOT EXISTS off_since   TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS off_reason  TEXT,
  ADD COLUMN IF NOT EXISTS group_index SMALLINT;

ALTER TABLE public.delivery_products
  ADD COLUMN IF NOT EXISTS off_since   TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS off_reason  TEXT,
  ADD COLUMN IF NOT EXISTS group_index SMALLINT;

DO $$
DECLARE
  v_tbl TEXT;
BEGIN
  FOREACH v_tbl IN ARRAY ARRAY['products', 'in_store_products', 'delivery_products'] LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_constraint
      WHERE conrelid = ('public.' || v_tbl)::regclass
        AND conname = v_tbl || '_group_index_range'
    ) THEN
      EXECUTE format(
        'ALTER TABLE public.%I ADD CONSTRAINT %I CHECK (group_index IS NULL OR (group_index >= 0 AND group_index <= 3))',
        v_tbl, v_tbl || '_group_index_range');
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM pg_constraint
      WHERE conrelid = ('public.' || v_tbl)::regclass
        AND conname = v_tbl || '_off_reason_length'
    ) THEN
      EXECUTE format(
        'ALTER TABLE public.%I ADD CONSTRAINT %I CHECK (off_reason IS NULL OR length(off_reason) <= 120)',
        v_tbl, v_tbl || '_off_reason_length');
    END IF;
  END LOOP;
END $$;

COMMENT ON COLUMN public.products.off_since IS
  'When this item was last taken off the menu. Stamped and cleared by the trigger products_sync_cafe_availability; never set by a client directly. Renders as "Off since 11:04" (SPEC 5F).';
COMMENT ON COLUMN public.products.off_reason IS
  'The owner''s own words for why it is off, at most 120 characters: "beans ran out". NULL when the item is on, or when it went off with no reason given.';
COMMENT ON COLUMN public.products.group_index IS
  '0..3, the slot in the store''s four catalogue groups (stores."productType0".."productType3"). NULL = not assigned to a group. SPEC 6: exactly four names, first required, no dynamic group creation. products.category keeps the free text.';

-- ── 4. is_available becomes the one real flag ───────────────────────────────
-- SECURITY INVOKER on purpose: it coerces columns, never raises, and must run
-- for every writer including the owner's PATCH through PostgREST.

CREATE OR REPLACE FUNCTION public.sync_cafe_item_availability()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  v_type  TEXT;
  v_stock INTEGER;
BEGIN
  -- Same normalisation as sync_product_mirror_from_products (20260321).
  v_type := upper(replace(COALESCE(NEW.product_type, 'DELIVERY'), '-', '_'));

  -- A DELIVERY product is left completely alone, columns included. Stock 0 is
  -- normal there (products.stock_count is NOT NULL DEFAULT 0 and much of the
  -- catalogue sits at 0 while still being sold, CLAUDE.md "Money and stock"),
  -- and commerce's cart reconciliation reads is_available
  -- (cart_repository.dart:260). Nothing in the shopper app changes.
  IF v_type <> 'IN_STORE' THEN
    RETURN NEW;
  END IF;

  -- Stock 0 IS Off, and not a second flag (SPEC 6, SPEC 12.4).
  v_stock := GREATEST(COALESCE(NEW.stock_count, 0), COALESCE(NEW.quantity, 0));
  IF v_stock <= 0 THEN
    NEW.is_available := FALSE;
  END IF;

  IF NEW.is_available IS NOT TRUE THEN
    -- On an UPDATE, a column the client did not send keeps its old value in
    -- NEW, so off_since survives an off -> off write and is stamped only on
    -- the on -> off transition (when the ELSE branch had cleared it).
    NEW.off_since  := COALESCE(NEW.off_since, now());
    NEW.off_reason := NULLIF(btrim(COALESCE(NEW.off_reason, '')), '');
  ELSE
    NEW.off_since  := NULL;
    NEW.off_reason := NULL;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.sync_cafe_item_availability() IS
  'Makes products.is_available the single availability flag for cafe items: an IN_STORE row with GREATEST(stock_count, quantity) = 0 is forced unavailable, off_since is stamped once and cleared when the item comes back. Never raises. A DELIVERY row returns unchanged on the first line, so the shopper catalogue and commerce''s cart reconciliation are untouched.';

DROP TRIGGER IF EXISTS products_sync_cafe_availability ON public.products;
CREATE TRIGGER products_sync_cafe_availability
  BEFORE INSERT OR UPDATE ON public.products
  FOR EACH ROW
  EXECUTE PROCEDURE public.sync_cafe_item_availability();

-- ── 5. One-time repair: cafe items already at zero stock ────────────────────
-- The UPDATE fires the trigger above, which also stamps off_since. No
-- off_reason is invented: the screens render "Off since HH:MM" with no reason
-- when there is none, and the owner can add one.

DO $$
DECLARE
  v_fixed INTEGER;
BEGIN
  WITH fixed AS (
    UPDATE public.products
    SET is_available = FALSE
    WHERE upper(replace(COALESCE(product_type, 'DELIVERY'), '-', '_')) = 'IN_STORE'
      AND is_available IS NOT FALSE
      AND GREATEST(COALESCE(stock_count, 0), COALESCE(quantity, 0)) <= 0
    RETURNING 1
  )
  SELECT count(*) INTO v_fixed FROM fixed;

  IF v_fixed > 0 THEN
    RAISE NOTICE 'Marked % in-store item(s) unavailable because their stock is 0 (SPEC 12.4: stock 0 and Off are the same state). Give an item stock to put it back.', v_fixed;
  ELSE
    RAISE NOTICE 'No in-store item needed the stock-0 repair.';
  END IF;
END $$;

-- ── 6. Backfill group_index from the store's four group names ──────────────
-- Only where products.category already equals one of the four slots, trimmed
-- and case-insensitively. Everything else stays NULL for the owner to set.

WITH slots AS (
  SELECT s.id AS store_id, 0::SMALLINT AS idx, lower(btrim(s."productType0")) AS name FROM public.stores s
  UNION ALL
  SELECT s.id, 1::SMALLINT, lower(btrim(s."productType1")) FROM public.stores s
  UNION ALL
  SELECT s.id, 2::SMALLINT, lower(btrim(s."productType2")) FROM public.stores s
  UNION ALL
  SELECT s.id, 3::SMALLINT, lower(btrim(s."productType3")) FROM public.stores s
),
named AS (
  SELECT store_id, idx, name FROM slots WHERE COALESCE(name, '') <> ''
)
UPDATE public.products p
SET group_index = n.idx
FROM named n
WHERE p.group_index IS NULL
  AND p.store_id::text = n.store_id::text
  AND lower(btrim(COALESCE(p.category, ''))) = n.name;

-- ── 7. Mirror the three new columns ─────────────────────────────────────────
-- See the header: the name starts `tr_sync_product_mirror_zz_` so it sorts
-- AFTER `tr_sync_product_mirror_from_products`, which creates the mirror row.

CREATE OR REPLACE FUNCTION public.sync_product_mirror_cafe_fields()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  UPDATE public.in_store_products
  SET off_since = NEW.off_since,
      off_reason = NEW.off_reason,
      group_index = NEW.group_index
  WHERE id = NEW.id;

  UPDATE public.delivery_products
  SET off_since = NEW.off_since,
      off_reason = NEW.off_reason,
      group_index = NEW.group_index
  WHERE id = NEW.id;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION public.sync_product_mirror_cafe_fields() IS
  'Copies off_since, off_reason and group_index onto delivery_products and in_store_products. A second trigger rather than a rewrite of sync_product_mirror_from_products, whose explicit column list would otherwise have to be reproduced. Its trigger name sorts after that one on purpose.';

DROP TRIGGER IF EXISTS tr_sync_product_mirror_zz_cafe_fields ON public.products;
CREATE TRIGGER tr_sync_product_mirror_zz_cafe_fields
  AFTER INSERT OR UPDATE ON public.products
  FOR EACH ROW
  EXECUTE PROCEDURE public.sync_product_mirror_cafe_fields();

-- Backfill the mirrors once for rows written before this trigger existed.
UPDATE public.in_store_products m
SET off_since = p.off_since,
    off_reason = p.off_reason,
    group_index = p.group_index
FROM public.products p
WHERE m.id = p.id
  AND (m.off_since IS DISTINCT FROM p.off_since
       OR m.off_reason IS DISTINCT FROM p.off_reason
       OR m.group_index IS DISTINCT FROM p.group_index);

UPDATE public.delivery_products m
SET off_since = p.off_since,
    off_reason = p.off_reason,
    group_index = p.group_index
FROM public.products p
WHERE m.id = p.id
  AND (m.off_since IS DISTINCT FROM p.off_since
       OR m.off_reason IS DISTINCT FROM p.off_reason
       OR m.group_index IS DISTINCT FROM p.group_index);

-- ── 8. product_options: the option definitions ─────────────────────────────
-- SPEC 6.1: Option { kind: 'size'|'milk'|'addon', name, priceOnTop }, and
-- SPEC 5F/12.5: three kinds only, each with exactly one DEFAULT.

CREATE TABLE IF NOT EXISTS public.product_options (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id   UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
  store_id     UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  kind         TEXT NOT NULL,
  name         TEXT NOT NULL,
  price_on_top DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  is_default   BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order   INTEGER NOT NULL DEFAULT 0,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.product_options'::regclass
                   AND conname = 'product_options_kind_known') THEN
    ALTER TABLE public.product_options
      ADD CONSTRAINT product_options_kind_known
      CHECK (kind IN ('size', 'milk', 'addon'));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.product_options'::regclass
                   AND conname = 'product_options_name_shape') THEN
    ALTER TABLE public.product_options
      ADD CONSTRAINT product_options_name_shape
      CHECK (btrim(name) <> '' AND length(name) <= 60);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.product_options'::regclass
                   AND conname = 'product_options_price_range') THEN
    ALTER TABLE public.product_options
      ADD CONSTRAINT product_options_price_range
      CHECK (price_on_top >= 0 AND price_on_top <= 100000);
  END IF;
END $$;

-- One name per kind per item, however it is cased or padded.
CREATE UNIQUE INDEX IF NOT EXISTS idx_product_options_name
  ON public.product_options (product_id, kind, lower(btrim(name)));

-- At MOST one default per kind. The triggers below supply the "at least one".
CREATE UNIQUE INDEX IF NOT EXISTS idx_product_options_one_default
  ON public.product_options (product_id, kind)
  WHERE is_default;

CREATE INDEX IF NOT EXISTS idx_product_options_product
  ON public.product_options (product_id, kind, sort_order);

CREATE INDEX IF NOT EXISTS idx_product_options_store
  ON public.product_options (store_id);

COMMENT ON TABLE public.product_options IS
  'Option definitions for a menu item: SPEC 6.1 Option { kind in size|milk|addon, name, priceOnTop }, exactly one default per kind. A round line does NOT reference these rows; it freezes a snapshot into cafe_round_lines.options at send, so repricing an option never rewrites a printed slip.';

COMMENT ON COLUMN public.product_options.price_on_top IS
  'Added to the item price for this line. SPEC 6.1: tab total = SUM (unitPrice + SUM priceOnTop) x qty. Priced on the SERVER by pos_submit_order; a client never sends money.';

-- Exactly one default per (product, kind), as long as the kind has a row.
-- pg_trigger_depth() stops the recursive pass: when this trigger clears the
-- siblings' is_default, their own firing returns immediately.
CREATE OR REPLACE FUNCTION public.enforce_product_option_default()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF pg_trigger_depth() > 1 THEN
    RETURN NEW;
  END IF;

  IF NEW.is_default THEN
    -- Clear the previous default BEFORE this row lands, so the partial unique
    -- index never sees two.
    UPDATE public.product_options
    SET is_default = FALSE
    WHERE product_id = NEW.product_id
      AND kind = NEW.kind
      AND id <> NEW.id
      AND is_default;
  ELSE
    -- The first option of a kind is the default, and the only default cannot
    -- be un-set: there is always exactly one.
    IF NOT EXISTS (
      SELECT 1 FROM public.product_options o
      WHERE o.product_id = NEW.product_id
        AND o.kind = NEW.kind
        AND o.id <> NEW.id
        AND o.is_default
    ) THEN
      NEW.is_default := TRUE;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS product_options_enforce_default ON public.product_options;
CREATE TRIGGER product_options_enforce_default
  BEFORE INSERT OR UPDATE ON public.product_options
  FOR EACH ROW
  EXECUTE PROCEDURE public.enforce_product_option_default();

-- Deleting the default promotes the next option of that kind.
CREATE OR REPLACE FUNCTION public.promote_product_option_default()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  v_next UUID;
BEGIN
  IF pg_trigger_depth() > 1 OR NOT OLD.is_default THEN
    RETURN NULL;
  END IF;

  SELECT o.id INTO v_next
  FROM public.product_options o
  WHERE o.product_id = OLD.product_id
    AND o.kind = OLD.kind
  ORDER BY o.sort_order, lower(btrim(o.name)), o.id
  LIMIT 1;

  IF v_next IS NOT NULL THEN
    UPDATE public.product_options SET is_default = TRUE WHERE id = v_next;
  END IF;

  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS product_options_promote_default ON public.product_options;
CREATE TRIGGER product_options_promote_default
  AFTER DELETE ON public.product_options
  FOR EACH ROW
  EXECUTE PROCEDURE public.promote_product_option_default();

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'set_row_updated_at'
  ) THEN
    DROP TRIGGER IF EXISTS set_product_options_updated_at ON public.product_options;
    CREATE TRIGGER set_product_options_updated_at
      BEFORE UPDATE ON public.product_options
      FOR EACH ROW
      EXECUTE PROCEDURE public.set_row_updated_at();
  END IF;
END $$;

-- ── 9. Access rules for product_options ─────────────────────────────────────
-- Read: everyone, like `products` itself (products_select_all is USING true).
-- The QR menu shows a guest the sizes and the milks, so the read must be as
-- open as the item it belongs to and no more: there is nothing private here.
-- Write: the store owner, through `stores.owner_id`, like products.

ALTER TABLE public.product_options ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.product_options FROM PUBLIC;
REVOKE ALL ON public.product_options FROM anon, authenticated;
GRANT SELECT ON public.product_options TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.product_options TO authenticated;

DROP POLICY IF EXISTS "product_options_select_all" ON public.product_options;
CREATE POLICY "product_options_select_all"
  ON public.product_options
  FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "product_options_write_store_owner" ON public.product_options;
CREATE POLICY "product_options_write_store_owner"
  ON public.product_options
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.stores s
      WHERE s.id = product_options.store_id
        AND s.owner_id = auth.uid()::text
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.stores s
      WHERE s.id = product_options.store_id
        AND s.owner_id = auth.uid()::text
    )
    AND EXISTS (
      -- The option must belong to a product of the SAME store, or an owner
      -- could hang options off someone else's item.
      SELECT 1 FROM public.products p
      WHERE p.id = product_options.product_id
        AND p.store_id::text = product_options.store_id::text
    )
  );

DO $$
BEGIN
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.product_options;
  EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN undefined_object THEN
      RAISE NOTICE 'Publication supabase_realtime is missing; product_options will not stream.';
  END;
END $$;

-- ── 10. Closing assertion ───────────────────────────────────────────────────

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = 'product_options' AND c.relrowsecurity
  ) THEN
    RAISE EXCEPTION 'cafe_item_options aborted: row level security is not enabled on public.product_options. Nothing was changed.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid = 'public.products'::regclass
      AND t.tgname = 'products_sync_cafe_availability'
      AND t.tgenabled <> 'D'
  ) THEN
    RAISE EXCEPTION 'cafe_item_options aborted: trigger products_sync_cafe_availability is missing or disabled, so is_available would not be the single flag. Nothing was changed.';
  END IF;

  -- Trigger firing order is by NAME for the same timing. If this ever stops
  -- being true the mirrors silently keep stale cafe columns.
  IF (SELECT count(*) FROM pg_trigger t
      WHERE t.tgrelid = 'public.products'::regclass
        AND NOT t.tgisinternal
        AND t.tgname = 'tr_sync_product_mirror_zz_cafe_fields') = 1
     AND EXISTS (
       SELECT 1 FROM pg_trigger t
       WHERE t.tgrelid = 'public.products'::regclass
         AND t.tgname = 'tr_sync_product_mirror_from_products'
         AND t.tgname > 'tr_sync_product_mirror_zz_cafe_fields'
     ) THEN
    RAISE EXCEPTION 'cafe_item_options aborted: tr_sync_product_mirror_zz_cafe_fields would fire before the mirror row exists. Nothing was changed.';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. The columns and their constraints:
--    select table_name, column_name, data_type
--      from information_schema.columns
--     where table_schema = 'public'
--       and table_name in ('products','in_store_products','delivery_products')
--       and column_name in ('off_since','off_reason','group_index')
--     order by 1, 2;
--    -> nine rows.
--
-- 2. What the stock-0 repair took off, and why:
--    select id, name, stock_count, quantity, is_available, off_since, off_reason
--      from public.products
--     where upper(replace(coalesce(product_type,'DELIVERY'),'-','_')) = 'IN_STORE'
--       and is_available is false
--     order by off_since desc;
--
-- 3. NO delivery product was touched (this must return 0):
--    select count(*) from public.products
--     where upper(replace(coalesce(product_type,'DELIVERY'),'-','_')) <> 'IN_STORE'
--       and off_since is not null;
--
-- 4. The mirrors carry the new columns:
--    select p.id, p.is_available, p.off_since, m.is_available, m.off_since
--      from public.products p
--      join public.in_store_products m on m.id = p.id
--     where p.off_since is distinct from m.off_since;
--    -> 0 rows.
--
-- 5. group_index backfill, per store:
--    select s.business_name, p.group_index, count(*)
--      from public.products p join public.stores s on s.id = p.store_id
--     group by 1, 2 order by 1, 2;
--
-- 6. Exactly one default per kind, once options exist (must return 0 rows):
--    select product_id, kind, count(*) filter (where is_default) as defaults,
--           count(*) as options
--      from public.product_options
--     group by 1, 2
--    having count(*) filter (where is_default) <> 1;
--
-- 7. Who may write product_options:
--    select policyname, cmd, roles from pg_policies
--     where schemaname = 'public' and tablename = 'product_options';
--    -> product_options_select_all (SELECT), product_options_write_store_owner (ALL).
