-- 20261122_store_sub_type.sql
-- ============================================================================
-- WHAT
--   Adds the nullable column public.stores.sub_type (text): a store's sub-type
--   within one of its categories, written as '<category-slug>.<sub-slug>'
--   (for example 'pets.grooming'). The list of valid ids lives in the app,
--   in lib/config/store_sub_types.dart. The database checks only the shape:
--   NULL, or ^[a-z0-9_]+\.[a-z0-9_]+$ and at most 64 characters.
--   It also adds the partial index idx_stores_sub_type.
--
-- WHY
--   The redesign's category page filters a category's stores by sub-type
--   (Pets: Food, Grooming, Vets, Accessories ...). The CTO approved building
--   it on 2026-11-22.
--
-- ACCESS (checked, nothing to change)
--   - Owners already update this column the way they update every other
--     store column. stores_update_owner is FOR UPDATE USING/WITH CHECK
--     (auth.uid()::text = owner_id) with no column list
--     (20260314_init_schema.sql:497-498).
--   - No migration grants or revokes UPDATE per column on stores.
--   - StoreRepository.updateStore writes the table directly. There is no RPC
--     with a fixed column list, so no RPC signature changes and there is no
--     PGRST203 risk.
--   - stores_guard_derived_columns (20260917) coerces only rating,
--     review_count and ranking_score.
--   - SELECT stays stores_select_all (true). The column is not sensitive.
--
-- INDEX
--   stores.category is a comma list ('Fashion,shopping'), so an index on
--   (category, sub_type) cannot answer "stores in Pets". The sub-type id
--   already carries its category as a prefix, so one partial btree on
--   sub_type alone serves both lookups:
--     - sub_type = 'pets.grooming' (exact sub-type);
--     - sub_type LIKE 'pets.%' (every sub-typed store in a category).
--       That lookup needs text_pattern_ops, because the database collation
--       is not C.
--   The index is partial (WHERE sub_type IS NOT NULL) because most rows are
--   NULL.
--
-- DEPENDENCIES
--   Needs only the applied schema. It is independent of every pending
--   migration and can be applied in any order. Idempotent: safe to re-run.
--
-- ROLLBACK
--   DROP INDEX IF EXISTS public.idx_stores_sub_type;
--   ALTER TABLE public.stores DROP CONSTRAINT IF EXISTS stores_sub_type_format;
--   ALTER TABLE public.stores DROP COLUMN IF EXISTS sub_type;
--   (Dropping the column discards every owner's chosen sub-type.)
-- ============================================================================

ALTER TABLE public.stores
  ADD COLUMN IF NOT EXISTS sub_type text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
      FROM pg_constraint
     WHERE conname = 'stores_sub_type_format'
       AND conrelid = 'public.stores'::regclass
  ) THEN
    ALTER TABLE public.stores
      ADD CONSTRAINT stores_sub_type_format
      CHECK (
        sub_type IS NULL
        OR (
          char_length(sub_type) <= 64
          AND sub_type ~ '^[a-z0-9_]+\.[a-z0-9_]+$'
        )
      );
  END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS idx_stores_sub_type
  ON public.stores (sub_type text_pattern_ops)
  WHERE sub_type IS NOT NULL;

COMMENT ON COLUMN public.stores.sub_type IS
  'Store sub-type within a category, ''<category-slug>.<sub-slug>'' (e.g. pets.grooming); NULL = none chosen. Valid ids: lib/config/store_sub_types.dart. 20261122_store_sub_type.sql';

-- PostgREST must see the new column before the app's writes can use it.
NOTIFY pgrst, 'reload schema';
