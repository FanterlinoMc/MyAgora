-- Product groups as real records (CTO, 2026-12-02).
--
-- BEFORE: a store's groups were four text columns (stores."productType0..3")
-- and a product's group was that name copied into products.category. Renaming
-- or clearing a group left its products behind under a name that no longer
-- existed, and no store could have a fifth group.
--
-- AFTER:
--   * store_product_groups holds the groups: at most 20 per store, names 2 to
--     40 characters, no name twice in a store (case and spaces ignored).
--   * products.group_id is the link. It is NOT NULL and its foreign key
--     refuses deleting a group that still has products, so a product without a
--     group cannot exist.
--   * Owners change groups only through store_group_add / _rename / _delete /
--     store_groups_reorder. Each is one transaction that carries every product
--     of the group with it.
--   * Copies the server keeps in step, for readers that already use them:
--     products.category (the name), products.group_index (the position, now
--     0..19), stores.product_group_names (every name, in order), and
--     stores."productType0..3" (the first four, for older app versions). The
--     delivery_products / in_store_products mirrors follow by their existing
--     triggers.
--
-- OLDER APP VERSIONS keep working: they send category text, and the trigger
-- resolves it to the group. Their four-box groups screen still names a new
-- store's first groups; on a store that has groups, a save that would change
-- them fails ('groups_managed') instead of leaving products behind.
--
-- STOPS ITSELF (nothing applied) if any product's category matches none of its
-- store's groups. Checked 2026-12-02: 45 of 45 match. Not re-runnable: a second
-- run fails on the first CREATE and changes nothing.
--
-- To change groups by hand, use the functions, not the table: a direct UPDATE
-- of store_product_groups does not refresh the copies until
-- store_groups_sync(store_id) runs.

BEGIN;

-- 1. Tables and columns -----------------------------------------------------

CREATE TABLE public.store_product_groups (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name       TEXT NOT NULL CHECK (char_length(name) BETWEEN 2 AND 40),
  position   SMALLINT NOT NULL DEFAULT 0 CHECK (position >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  -- Target of the products foreign key: a product can only be in a group of
  -- its own store.
  UNIQUE (id, store_id)
);

-- How two names are compared.
CREATE FUNCTION public.store_group_key(p_name TEXT)
RETURNS TEXT LANGUAGE sql IMMUTABLE
SET search_path TO 'pg_catalog'
AS $$ SELECT lower(btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'))) $$;

CREATE UNIQUE INDEX store_product_groups_store_name
  ON public.store_product_groups (store_id, public.store_group_key(name));

ALTER TABLE public.store_product_groups ENABLE ROW LEVEL SECURITY;
CREATE POLICY store_product_groups_select_all
  ON public.store_product_groups FOR SELECT USING (true);
-- No write policy: writes go through the functions below.
REVOKE ALL ON public.store_product_groups FROM anon, authenticated;
GRANT SELECT ON public.store_product_groups TO anon, authenticated;

ALTER TABLE public.stores
  ADD COLUMN product_group_names TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE public.products ADD COLUMN group_id UUID;

ALTER TABLE public.products
  DROP CONSTRAINT IF EXISTS products_group_index_range,
  ADD CONSTRAINT products_group_index_range
    CHECK (group_index IS NULL OR group_index BETWEEN 0 AND 19);
ALTER TABLE public.in_store_products
  DROP CONSTRAINT IF EXISTS in_store_products_group_index_range,
  ADD CONSTRAINT in_store_products_group_index_range
    CHECK (group_index IS NULL OR group_index BETWEEN 0 AND 19);
ALTER TABLE public.delivery_products
  DROP CONSTRAINT IF EXISTS delivery_products_group_index_range,
  ADD CONSTRAINT delivery_products_group_index_range
    CHECK (group_index IS NULL OR group_index BETWEEN 0 AND 19);

-- 2. The product's group ----------------------------------------------------

-- Decides group_id, then writes the two copies from it. An explicit new
-- group_id wins; otherwise a changed category is looked up by name. An update
-- whose name matches no group keeps the product where it is (a form opened
-- before a rename still sends the old name). An insert with no matching group
-- is refused.
CREATE FUNCTION public.products_set_group()
RETURNS trigger LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_group UUID;
  v_name  TEXT;
  v_pos   SMALLINT;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_group := NEW.group_id;
    IF v_group IS NULL THEN
      SELECT g.id INTO v_group
      FROM public.store_product_groups g
      WHERE g.store_id = NEW.store_id
        AND public.store_group_key(g.name) = public.store_group_key(NEW.category);
    END IF;
  ELSE
    v_group := coalesce(NEW.group_id, OLD.group_id);
    IF v_group = OLD.group_id AND NEW.category IS DISTINCT FROM OLD.category THEN
      SELECT g.id INTO v_group
      FROM public.store_product_groups g
      WHERE g.store_id = NEW.store_id
        AND public.store_group_key(g.name) = public.store_group_key(NEW.category);
      v_group := coalesce(v_group, OLD.group_id);
    END IF;
  END IF;

  SELECT g.name, g.position INTO v_name, v_pos
  FROM public.store_product_groups g
  WHERE g.id = v_group AND g.store_id = NEW.store_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'group_required'
      USING DETAIL = 'A product must be in one of its store''s groups.';
  END IF;

  NEW.group_id    := v_group;
  NEW.category    := v_name;
  NEW.group_index := v_pos;
  RETURN NEW;
END;
$$;

-- 3. The copies -------------------------------------------------------------

-- Closes gaps in the order, then refreshes every copy of this store's groups.
CREATE FUNCTION public.store_groups_sync(p_store_id UUID)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_names TEXT[];
BEGIN
  UPDATE public.store_product_groups g
  SET position = r.pos
  FROM (
    SELECT s.id,
           (row_number() OVER (ORDER BY s.position, s.created_at, s.id) - 1)::SMALLINT AS pos
    FROM public.store_product_groups s
    WHERE s.store_id = p_store_id
  ) r
  WHERE g.id = r.id AND g.position <> r.pos;

  SELECT coalesce(array_agg(g.name ORDER BY g.position), '{}') INTO v_names
  FROM public.store_product_groups g
  WHERE g.store_id = p_store_id;

  UPDATE public.stores
  SET product_group_names = v_names,
      "productType0" = coalesce(v_names[1], ''),
      "productType1" = coalesce(v_names[2], ''),
      "productType2" = coalesce(v_names[3], ''),
      "productType3" = coalesce(v_names[4], '')
  WHERE id = p_store_id;

  -- products_set_group writes the values; this only picks the stale rows.
  UPDATE public.products p
  SET group_id = p.group_id
  FROM public.store_product_groups g
  WHERE p.store_id = p_store_id
    AND g.id = p.group_id
    AND (p.category IS DISTINCT FROM g.name
         OR p.group_index IS DISTINCT FROM g.position);
END;
$$;
REVOKE ALL ON FUNCTION public.store_groups_sync(UUID) FROM PUBLIC, anon, authenticated;

-- 4. Stores: the copies are the server's ------------------------------------

-- Runs as the caller, so current_user tells an app write from the functions
-- here (the rule guard_stores_derived_columns uses).
CREATE FUNCTION public.stores_guard_groups()
RETURNS trigger LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.product_group_names := '{}';
    RETURN NEW;
  END IF;

  NEW.product_group_names := OLD.product_group_names;
  IF (coalesce(NEW."productType0", ''), coalesce(NEW."productType1", ''),
      coalesce(NEW."productType2", ''), coalesce(NEW."productType3", ''))
     IS DISTINCT FROM
     (coalesce(OLD."productType0", ''), coalesce(OLD."productType1", ''),
      coalesce(OLD."productType2", ''), coalesce(OLD."productType3", ''))
     AND EXISTS (SELECT 1 FROM public.store_product_groups g WHERE g.store_id = NEW.id)
  THEN
    RAISE EXCEPTION 'groups_managed'
      USING DETAIL = 'Product groups are changed with the store_group functions.';
  END IF;
  RETURN NEW;
END;
$$;

-- A store with no groups whose four names were just filled in (an older app
-- version's groups screen): make them real groups.
CREATE FUNCTION public.stores_seed_groups()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.store_product_groups g WHERE g.store_id = NEW.id) THEN
    RETURN NULL;
  END IF;

  INSERT INTO public.store_product_groups (store_id, name, position)
  SELECT DISTINCT ON (public.store_group_key(u.raw))
         NEW.id,
         left(btrim(regexp_replace(u.raw, '\s+', ' ', 'g')), 40),
         (u.ord - 1)::SMALLINT
  FROM unnest(ARRAY[NEW."productType0", NEW."productType1",
                    NEW."productType2", NEW."productType3"])
       WITH ORDINALITY AS u(raw, ord)
  WHERE char_length(public.store_group_key(u.raw)) >= 2
  ORDER BY public.store_group_key(u.raw), u.ord;

  IF FOUND THEN
    PERFORM public.store_groups_sync(NEW.id);
  END IF;
  RETURN NULL;
END;
$$;
REVOKE ALL ON FUNCTION public.stores_seed_groups() FROM PUBLIC, anon, authenticated;

-- 5. Backfill ---------------------------------------------------------------

INSERT INTO public.store_product_groups (store_id, name, position)
SELECT DISTINCT ON (s.id, public.store_group_key(u.raw))
       s.id, btrim(regexp_replace(u.raw, '\s+', ' ', 'g')), (u.ord - 1)::SMALLINT
FROM public.stores s
CROSS JOIN LATERAL unnest(ARRAY[s."productType0", s."productType1",
                                s."productType2", s."productType3"])
     WITH ORDINALITY AS u(raw, ord)
WHERE char_length(public.store_group_key(u.raw)) >= 2
ORDER BY s.id, public.store_group_key(u.raw), u.ord;

UPDATE public.products p
SET group_id = g.id
FROM public.store_product_groups g
WHERE g.store_id = p.store_id
  AND public.store_group_key(g.name) = public.store_group_key(p.category);

DO $$
DECLARE v_left INTEGER;
BEGIN
  SELECT count(*) INTO v_left FROM public.products WHERE group_id IS NULL;
  IF v_left > 0 THEN
    RAISE EXCEPTION '% product(s) match none of their store''s groups; nothing was applied', v_left;
  END IF;
END;
$$;

-- NO ACTION, not RESTRICT: deleting a store removes its products and its
-- groups in one statement, and the check must wait until both are gone.
ALTER TABLE public.products
  ALTER COLUMN group_id SET NOT NULL,
  ADD CONSTRAINT products_group_fkey
    FOREIGN KEY (group_id, store_id)
    REFERENCES public.store_product_groups (id, store_id);
CREATE INDEX products_group_id_idx ON public.products (group_id, store_id);

CREATE TRIGGER products_set_group
  BEFORE INSERT OR UPDATE ON public.products
  FOR EACH ROW EXECUTE FUNCTION public.products_set_group();
CREATE TRIGGER stores_guard_groups
  BEFORE INSERT OR UPDATE ON public.stores
  FOR EACH ROW EXECUTE FUNCTION public.stores_guard_groups();

-- Fills product_group_names and every group_index.
DO $$
DECLARE v_store UUID;
BEGIN
  FOR v_store IN SELECT DISTINCT g.store_id FROM public.store_product_groups g LOOP
    PERFORM public.store_groups_sync(v_store);
  END LOOP;
END;
$$;

CREATE TRIGGER stores_seed_groups
  AFTER INSERT OR UPDATE OF "productType0", "productType1", "productType2", "productType3"
  ON public.stores
  FOR EACH ROW EXECUTE FUNCTION public.stores_seed_groups();

-- 6. What an owner can do ---------------------------------------------------
-- Errors are one word in the message: group_forbidden, group_name_length,
-- group_name_taken, group_limit, group_last, group_not_empty, group_order.

-- Checks the caller owns the store and locks it, so two group changes to one
-- store run one after the other.
CREATE FUNCTION public.store_groups_authorize(p_store_id UUID)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  PERFORM 1 FROM public.stores
  WHERE id = p_store_id AND owner_id = auth.uid()::text
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'group_forbidden';
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.store_groups_authorize(UUID) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.store_group_add(p_store_id UUID, p_name TEXT)
RETURNS UUID LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_name  TEXT := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  v_count INTEGER;
  v_id    UUID;
BEGIN
  PERFORM public.store_groups_authorize(p_store_id);
  IF char_length(v_name) NOT BETWEEN 2 AND 40 THEN
    RAISE EXCEPTION 'group_name_length';
  END IF;
  SELECT count(*) INTO v_count
  FROM public.store_product_groups g WHERE g.store_id = p_store_id;
  IF v_count >= 20 THEN
    RAISE EXCEPTION 'group_limit';
  END IF;

  INSERT INTO public.store_product_groups (store_id, name, position)
  VALUES (p_store_id, v_name, v_count)
  RETURNING id INTO v_id;
  PERFORM public.store_groups_sync(p_store_id);
  RETURN v_id;
EXCEPTION WHEN unique_violation THEN
  RAISE EXCEPTION 'group_name_taken';
END;
$$;

CREATE FUNCTION public.store_group_rename(p_group_id UUID, p_name TEXT)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_name  TEXT := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  v_store UUID;
BEGIN
  SELECT g.store_id INTO v_store
  FROM public.store_product_groups g WHERE g.id = p_group_id;
  PERFORM public.store_groups_authorize(v_store);
  IF char_length(v_name) NOT BETWEEN 2 AND 40 THEN
    RAISE EXCEPTION 'group_name_length';
  END IF;

  UPDATE public.store_product_groups SET name = v_name WHERE id = p_group_id;
  PERFORM public.store_groups_sync(v_store);
EXCEPTION WHEN unique_violation THEN
  RAISE EXCEPTION 'group_name_taken';
END;
$$;

-- p_move_to: the group that takes this one's products. Needed only when it
-- has any.
CREATE FUNCTION public.store_group_delete(p_group_id UUID, p_move_to UUID DEFAULT NULL)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_store UUID;
BEGIN
  SELECT g.store_id INTO v_store
  FROM public.store_product_groups g WHERE g.id = p_group_id;
  PERFORM public.store_groups_authorize(v_store);

  IF NOT EXISTS (SELECT 1 FROM public.store_product_groups g
                 WHERE g.store_id = v_store AND g.id <> p_group_id) THEN
    RAISE EXCEPTION 'group_last';
  END IF;

  IF p_move_to IS NOT NULL THEN
    IF p_move_to = p_group_id
       OR NOT EXISTS (SELECT 1 FROM public.store_product_groups g
                      WHERE g.id = p_move_to AND g.store_id = v_store) THEN
      RAISE EXCEPTION 'group_forbidden';
    END IF;
    UPDATE public.products SET group_id = p_move_to WHERE group_id = p_group_id;
  END IF;

  DELETE FROM public.store_product_groups WHERE id = p_group_id;
  PERFORM public.store_groups_sync(v_store);
EXCEPTION WHEN foreign_key_violation THEN
  RAISE EXCEPTION 'group_not_empty';
END;
$$;

-- p_group_ids: every group of the store, once each, in the new order.
CREATE FUNCTION public.store_groups_reorder(p_store_id UUID, p_group_ids UUID[])
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  PERFORM public.store_groups_authorize(p_store_id);
  IF (SELECT array_agg(g.id ORDER BY g.id) FROM public.store_product_groups g
      WHERE g.store_id = p_store_id)
     IS DISTINCT FROM
     (SELECT array_agg(x ORDER BY x) FROM unnest(p_group_ids) x) THEN
    RAISE EXCEPTION 'group_order';
  END IF;

  UPDATE public.store_product_groups g
  SET position = (u.ord - 1)::SMALLINT
  FROM unnest(p_group_ids) WITH ORDINALITY AS u(id, ord)
  WHERE g.id = u.id;
  PERFORM public.store_groups_sync(p_store_id);
END;
$$;

REVOKE ALL ON FUNCTION
  public.store_group_add(UUID, TEXT),
  public.store_group_rename(UUID, TEXT),
  public.store_group_delete(UUID, UUID),
  public.store_groups_reorder(UUID, UUID[])
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION
  public.store_group_add(UUID, TEXT),
  public.store_group_rename(UUID, TEXT),
  public.store_group_delete(UUID, UUID),
  public.store_groups_reorder(UUID, UUID[])
  TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;
