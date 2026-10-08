-- ============================================================================
-- MIGRATION 003: PRODUCTION VALIDATION FIXES
-- Applied: 2026-09-12
-- Resolves:
--   1. Role constraint: 'client' -> 'customer' normalization in trigger
--   2. transaction_ledger: user_id nullable for platform entries; balance_after_ugx defaults to 0
--   3. RLS: users directory read for authenticated clients
--   4. RLS: customer_profiles CRUD for own profile
--   5. RLS: transaction_ledger allow customer reads for own payment entries
--   6. Storage: RLS policies for verification-documents bucket
-- ============================================================================

-- 1. Allow 'client' in role check (normalized by trigger below)
ALTER TABLE public.users
  DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE public.users
  ADD CONSTRAINT users_role_check
  CHECK (role IN ('customer', 'client', 'technician', 'electrician', 'engineer', 'admin'));

-- 2. Auth sync trigger: normalize 'client' -> 'customer', populate profiles
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  v_role TEXT;
BEGIN
  v_role := COALESCE(new.raw_user_meta_data->>'role', 'customer');
  IF v_role = 'client' THEN
    v_role := 'customer';
  END IF;

  INSERT INTO public.users (id, email, full_name, role)
  VALUES (
    new.id,
    new.email,
    COALESCE(new.raw_user_meta_data->>'full_name', 'User'),
    v_role
  )
  ON CONFLICT (id) DO NOTHING;

  IF v_role = 'customer' THEN
    INSERT INTO public.customer_profiles (user_id) VALUES (new.id)
    ON CONFLICT (user_id) DO NOTHING;
  ELSE
    INSERT INTO public.professional_profiles (user_id, professional_category, verification_status)
    VALUES (new.id, v_role, 'not_started')
    ON CONFLICT (user_id) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. transaction_ledger: user_id nullable (platform_commission has no user),
--    balance_after_ugx defaults to 0.00
ALTER TABLE public.transaction_ledger
  ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE public.transaction_ledger
  ALTER COLUMN balance_after_ugx SET DEFAULT 0.00;

-- 4. RLS: users directory read — authenticated users see all active, non-suspended users
DROP POLICY IF EXISTS "users_read_directory" ON public.users;
CREATE POLICY "users_read_directory" ON public.users
  FOR SELECT TO authenticated
  USING (is_active = true AND is_suspended = false);

-- 5. RLS: customer_profiles own CRUD
ALTER TABLE public.customer_profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "customer_profiles_own" ON public.customer_profiles;
CREATE POLICY "customer_profiles_own" ON public.customer_profiles
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- 6. RLS: transaction_ledger — customers can see their own payment entries too
DROP POLICY IF EXISTS "transaction_ledger_read_own" ON public.transaction_ledger;
CREATE POLICY "transaction_ledger_read_own" ON public.transaction_ledger
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR professional_id = current_professional_id()
  );

-- 7. Storage RLS: verification-documents bucket
DROP POLICY IF EXISTS "verification_docs_upload" ON storage.objects;
CREATE POLICY "verification_docs_upload" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'verification-documents');

DROP POLICY IF EXISTS "verification_docs_read" ON storage.objects;
CREATE POLICY "verification_docs_read" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'verification-documents'
    AND EXISTS (
      SELECT 1
      FROM public.verification_applications va
      JOIN public.professional_profiles pp ON pp.id = va.professional_id
      WHERE va.id::text = (string_to_array(name, '/'))[1]
        AND (pp.user_id = auth.uid() OR EXISTS (
          SELECT 1 FROM public.users u
          WHERE u.id = auth.uid() AND u.role = 'admin'
        ))
    )
  );
