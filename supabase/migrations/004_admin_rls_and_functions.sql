-- ============================================================================
-- Migration 004: Admin RLS Policies & Stored Procedures
-- Grants users with role = 'admin' administrative permissions across the platform
-- ============================================================================

-- 1. Helper function to check if current user is an admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid() AND role = 'admin'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Verification Applications: Admin Select & Update
DROP POLICY IF EXISTS "verification_applications_admin_select" ON public.verification_applications;
CREATE POLICY "verification_applications_admin_select" ON public.verification_applications
  FOR SELECT TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "verification_applications_admin_update" ON public.verification_applications;
CREATE POLICY "verification_applications_admin_update" ON public.verification_applications
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3. Verification Documents: Admin Select & Update
DROP POLICY IF EXISTS "verification_documents_admin_select" ON public.verification_documents;
CREATE POLICY "verification_documents_admin_select" ON public.verification_documents
  FOR SELECT TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "verification_documents_admin_update" ON public.verification_documents;
CREATE POLICY "verification_documents_admin_update" ON public.verification_documents
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 4. Professional Profiles: Admin Select All & Update Verification Status
DROP POLICY IF EXISTS "prof_profiles_admin_select" ON public.professional_profiles;
CREATE POLICY "prof_profiles_admin_select" ON public.professional_profiles
  FOR SELECT TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "prof_profiles_admin_update" ON public.professional_profiles;
CREATE POLICY "prof_profiles_admin_update" ON public.professional_profiles
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 5. Jobs: Admin Select All & Update (Arbitration)
DROP POLICY IF EXISTS "jobs_admin_select" ON public.jobs;
CREATE POLICY "jobs_admin_select" ON public.jobs
  FOR SELECT TO authenticated
  USING (public.is_admin());

DROP POLICY IF EXISTS "jobs_admin_update" ON public.jobs;
CREATE POLICY "jobs_admin_update" ON public.jobs
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 6. Transaction Ledger: Admin Select All (Financial Auditing)
DROP POLICY IF EXISTS "transaction_ledger_admin_select" ON public.transaction_ledger;
CREATE POLICY "transaction_ledger_admin_select" ON public.transaction_ledger
  FOR SELECT TO authenticated
  USING (public.is_admin());

-- 7. Payments: Admin Select All
DROP POLICY IF EXISTS "payments_admin_select" ON public.payments;
CREATE POLICY "payments_admin_select" ON public.payments
  FOR SELECT TO authenticated
  USING (public.is_admin());

-- 8. Customer Profiles: Admin Select All
DROP POLICY IF EXISTS "customer_profiles_admin_select" ON public.customer_profiles;
CREATE POLICY "customer_profiles_admin_select" ON public.customer_profiles
  FOR SELECT TO authenticated
  USING (public.is_admin());

-- 9. Users Directory: Admin Update
DROP POLICY IF EXISTS "users_admin_update" ON public.users;
CREATE POLICY "users_admin_update" ON public.users
  FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- ============================================================================
-- RPC: Approve Verification Application
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_approve_verification(
  p_application_id UUID,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_prof_id UUID;
  v_admin_id UUID;
BEGIN
  v_admin_id := auth.uid();
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: Only admins can approve verification applications';
  END IF;

  SELECT professional_id INTO v_prof_id
  FROM public.verification_applications
  WHERE id = p_application_id;

  IF v_prof_id IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  -- 1. Update application status
  UPDATE public.verification_applications
  SET status = 'approved',
      reviewed_by_admin_id = v_admin_id,
      reviewed_at = NOW(),
      admin_notes = p_notes,
      updated_at = NOW()
  WHERE id = p_application_id;

  -- 2. Update professional profile verification flags
  UPDATE public.professional_profiles
  SET is_verified = TRUE,
      verification_status = 'verified',
      verification_expiry_date = CURRENT_DATE + INTERVAL '1 year',
      updated_at = NOW()
  WHERE id = v_prof_id;

  -- 3. Record audit log entry
  INSERT INTO public.verification_audit_log (application_id, action, admin_id, notes)
  VALUES (p_application_id, 'approved', v_admin_id, p_notes);

  RETURN json_build_object(
    'success', true,
    'application_id', p_application_id,
    'professional_id', v_prof_id,
    'status', 'approved'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- RPC: Reject Verification Application
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_reject_verification(
  p_application_id UUID,
  p_reason TEXT DEFAULT 'Documentation requirements not met'
)
RETURNS JSON AS $$
DECLARE
  v_prof_id UUID;
  v_admin_id UUID;
BEGIN
  v_admin_id := auth.uid();
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: Only admins can reject verification applications';
  END IF;

  SELECT professional_id INTO v_prof_id
  FROM public.verification_applications
  WHERE id = p_application_id;

  IF v_prof_id IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  -- 1. Update application status
  UPDATE public.verification_applications
  SET status = 'rejected',
      reviewed_by_admin_id = v_admin_id,
      reviewed_at = NOW(),
      rejection_reason = p_reason,
      updated_at = NOW()
  WHERE id = p_application_id;

  -- 2. Update professional profile verification flags
  UPDATE public.professional_profiles
  SET is_verified = FALSE,
      verification_status = 'rejected',
      updated_at = NOW()
  WHERE id = v_prof_id;

  -- 3. Record audit log entry
  INSERT INTO public.verification_audit_log (application_id, action, admin_id, notes)
  VALUES (p_application_id, 'rejected', v_admin_id, p_reason);

  RETURN json_build_object(
    'success', true,
    'application_id', p_application_id,
    'professional_id', v_prof_id,
    'status', 'rejected'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- RPC: Resolve Disputed Job (Arbitration)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_resolve_dispute(
  p_job_id UUID,
  p_resolution TEXT, -- 'release_to_professional' or 'refund_customer'
  p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
  v_job RECORD;
  v_admin_id UUID;
BEGIN
  v_admin_id := auth.uid();
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: Only admins can arbitrate disputes';
  END IF;

  SELECT * INTO v_job FROM public.jobs WHERE id = p_job_id;
  IF v_job IS NULL THEN
    RAISE EXCEPTION 'Job not found';
  END IF;

  IF p_resolution = 'release_to_professional' THEN
    -- Release escrow by completing the job
    PERFORM public.complete_job(p_job_id);
    UPDATE public.jobs
    SET professional_notes = COALESCE(professional_notes, '') || E'\n[Arbitrated by Admin: Released to professional. Notes: ' || COALESCE(p_notes, 'N/A') || ']',
        updated_at = NOW()
    WHERE id = p_job_id;

  ELSIF p_resolution = 'refund_customer' THEN
    UPDATE public.jobs
    SET job_status = 'cancelled',
        payment_status = 'refunded',
        professional_notes = COALESCE(professional_notes, '') || E'\n[Arbitrated by Admin: Refunded customer. Notes: ' || COALESCE(p_notes, 'N/A') || ']',
        updated_at = NOW()
    WHERE id = p_job_id;

    -- Update payments record if exists
    IF v_job.payment_id IS NOT NULL THEN
      UPDATE public.payments
      SET status = 'refunded',
          updated_at = NOW()
      WHERE id = v_job.payment_id;
    END IF;
  ELSE
    RAISE EXCEPTION 'Invalid resolution: must be release_to_professional or refund_customer';
  END IF;

  RETURN json_build_object(
    'success', true,
    'job_id', p_job_id,
    'resolution', p_resolution
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
