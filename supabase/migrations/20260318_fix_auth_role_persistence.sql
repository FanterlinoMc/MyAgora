-- Keep role persistence stable across re-sign-in by backfilling user_roles
-- from public.users and enforcing non-null role values.

CREATE TABLE IF NOT EXISTS public.user_roles (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT CHECK (role IN ('customer', 'store_owner')) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'user_roles'
      AND policyname = 'Users can view their own role'
  ) THEN
    EXECUTE '
      CREATE POLICY "Users can view their own role"
      ON public.user_roles
      FOR SELECT
      USING (auth.uid() = user_id)
    ';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'user_roles'
      AND policyname = 'Users can insert their own role'
  ) THEN
    EXECUTE '
      CREATE POLICY "Users can insert their own role"
      ON public.user_roles
      FOR INSERT
      WITH CHECK (auth.uid() = user_id)
    ';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'user_roles'
      AND policyname = 'Users can update their own role'
  ) THEN
    EXECUTE '
      CREATE POLICY "Users can update their own role"
      ON public.user_roles
      FOR UPDATE
      USING (auth.uid() = user_id)
    ';
  END IF;
END $$;

UPDATE public.users
SET role = 'customer'
WHERE role IS NULL;

INSERT INTO public.user_roles (user_id, role, created_at)
SELECT
  id,
  role,
  COALESCE(created_at, NOW())
FROM public.users
WHERE
  (role = 'customer' AND EXISTS (
    SELECT 1 FROM public.customers WHERE customers.id = users.id
  ))
  OR
  (role = 'store_owner' AND EXISTS (
    SELECT 1 FROM public.stores WHERE stores.owner_id = users.id::text
  ))
ON CONFLICT (user_id) DO UPDATE
SET role = EXCLUDED.role;

ALTER TABLE public.user_roles
ALTER COLUMN role SET NOT NULL;

ALTER TABLE public.users
ALTER COLUMN role SET NOT NULL;
