-- ============================================================================
-- SUPABASE STORED PROCEDURES FOR WALLET & FINANCIAL CALCULATIONS
-- These are the source of truth for all balance calculations
-- ============================================================================

-- ============================================================================
-- UPDATE PROFESSIONAL BALANCE ON PAYMENT
-- Called when a job payment is successfully completed
-- ============================================================================

CREATE OR REPLACE FUNCTION update_professional_balance_on_payment(
  p_professional_id UUID,
  p_amount_ugx DECIMAL
)
RETURNS TABLE(
  total_earned DECIMAL,
  platform_commission DECIMAL,
  available_balance DECIMAL,
  pending_balance DECIMAL,
  withdrawn_amount DECIMAL
) AS $$
DECLARE
  v_commission_rate DECIMAL := 0.10; -- 10% platform commission
  v_commission_ugx DECIMAL;
  v_professional_earning_ugx DECIMAL;
BEGIN
  -- Calculate commission
  v_commission_ugx := p_amount_ugx * v_commission_rate;
  v_professional_earning_ugx := p_amount_ugx - v_commission_ugx;

  -- Update or create wallet record
  INSERT INTO public.professional_wallet (
    professional_id,
    total_earned_ugx,
    platform_commission_ugx,
    available_balance_ugx,
    pending_balance_ugx,
    withdrawn_amount_ugx
  ) VALUES (
    p_professional_id,
    v_professional_earning_ugx,
    v_commission_ugx,
    v_professional_earning_ugx,
    0,
    0
  )
  ON CONFLICT (professional_id) DO UPDATE SET
    total_earned_ugx = professional_wallet.total_earned_ugx + v_professional_earning_ugx,
    platform_commission_ugx = professional_wallet.platform_commission_ugx + v_commission_ugx,
    available_balance_ugx = professional_wallet.available_balance_ugx + v_professional_earning_ugx,
    last_reconciled_at = TIMEZONE('utc'::text, NOW()),
    updated_at = TIMEZONE('utc'::text, NOW())
  RETURNING
    total_earned_ugx,
    platform_commission_ugx,
    available_balance_ugx,
    pending_balance_ugx,
    withdrawn_amount_ugx;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- CALCULATE AVAILABLE BALANCE
-- Server-authoritative balance calculation (never trust client)
-- ============================================================================

CREATE OR REPLACE FUNCTION get_professional_available_balance(
  p_professional_id UUID
)
RETURNS TABLE(
  total_earned DECIMAL,
  platform_commission DECIMAL,
  available_balance DECIMAL,
  pending_balance DECIMAL,
  withdrawn_amount DECIMAL,
  net_available DECIMAL
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    pw.total_earned_ugx,
    pw.platform_commission_ugx,
    pw.available_balance_ugx,
    pw.pending_balance_ugx,
    pw.withdrawn_amount_ugx,
    (pw.available_balance_ugx - pw.pending_balance_ugx) AS net_available_ugx
  FROM public.professional_wallet pw
  WHERE pw.professional_id = p_professional_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- RECONCILE WALLET FROM LEDGER
-- Rebuild wallet state from immutable transaction ledger
-- Run periodically or on-demand for audits
-- ============================================================================

CREATE OR REPLACE FUNCTION reconcile_professional_wallet(
  p_professional_id UUID
)
RETURNS TABLE(
  professional_id UUID,
  total_earned DECIMAL,
  platform_commission DECIMAL,
  total_withdrawn DECIMAL,
  calculated_available DECIMAL,
  ledger_matches_wallet BOOLEAN,
  notes TEXT
) AS $$
DECLARE
  v_total_earned DECIMAL := 0;
  v_platform_commission DECIMAL := 0;
  v_total_withdrawn DECIMAL := 0;
  v_calculated_available DECIMAL := 0;
  v_current_wallet_available DECIMAL := 0;
  v_ledger_matches BOOLEAN := FALSE;
  v_notes TEXT := '';
BEGIN
  -- Calculate from transaction ledger
  SELECT
    COALESCE(SUM(CASE WHEN tl.transaction_type = 'professional_earning' THEN tl.amount_ugx ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN tl.transaction_type = 'platform_commission' THEN tl.amount_ugx ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN tl.transaction_type = 'withdrawal' AND tl.status = 'completed' THEN -tl.amount_ugx ELSE 0 END), 0)
  INTO
    v_total_earned,
    v_platform_commission,
    v_total_withdrawn
  FROM public.transaction_ledger tl
  WHERE tl.professional_id = p_professional_id AND tl.status = 'completed';

  v_calculated_available := v_total_earned - v_total_withdrawn;

  -- Get current wallet balance
  SELECT pw.available_balance_ugx INTO v_current_wallet_available
  FROM public.professional_wallet pw
  WHERE pw.professional_id = p_professional_id;

  -- Check for mismatches
  IF v_calculated_available = v_current_wallet_available THEN
    v_ledger_matches := TRUE;
    v_notes := 'Ledger matches wallet - no discrepancies';
  ELSE
    v_ledger_matches := FALSE;
    v_notes := 'MISMATCH: Ledger available = ' || v_calculated_available::TEXT ||
               ' but wallet shows ' || v_current_wallet_available::TEXT ||
               ' (difference: ' || (v_current_wallet_available - v_calculated_available)::TEXT || ')';
  END IF;

  RETURN QUERY
  SELECT
    p_professional_id,
    v_total_earned,
    v_platform_commission,
    v_total_withdrawn,
    v_calculated_available,
    v_ledger_matches,
    v_notes::TEXT;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- UPDATE RATING & REVIEW IMPACT ON PROFESSIONAL PROFILE
-- Called after a review is created
-- ============================================================================

CREATE OR REPLACE FUNCTION update_professional_rating_on_review(
  p_professional_id UUID
)
RETURNS TABLE(
  average_rating DECIMAL,
  total_reviews INTEGER
) AS $$
DECLARE
  v_new_avg_rating DECIMAL;
  v_new_total_reviews INTEGER;
BEGIN
  -- Calculate new average rating
  SELECT
    AVG(r.rating)::DECIMAL(3,2),
    COUNT(*)::INTEGER
  INTO
    v_new_avg_rating,
    v_new_total_reviews
  FROM public.reviews r
  WHERE r.professional_id = p_professional_id AND r.is_flagged = FALSE;

  -- Update professional profile
  UPDATE public.professional_profiles
  SET
    average_rating = COALESCE(v_new_avg_rating, 0),
    total_reviews = v_new_total_reviews,
    updated_at = TIMEZONE('utc'::text, NOW())
  WHERE id = p_professional_id
  RETURNING average_rating, total_reviews;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- CREATE JOB FROM SERVICE REQUEST
-- Atomically creates a job when professional accepts a request
-- ============================================================================

CREATE OR REPLACE FUNCTION create_job_from_service_request(
  p_service_request_id UUID,
  p_accepted_amount_ugx DECIMAL
)
RETURNS TABLE(
  job_id UUID,
  job_status TEXT,
  service_request_status TEXT
) AS $$
DECLARE
  v_job_id UUID;
  v_service_request RECORD;
BEGIN
  -- Fetch and lock the service request
  SELECT sr.* INTO v_service_request
  FROM public.service_requests sr
  WHERE sr.id = p_service_request_id
  FOR UPDATE;

  IF v_service_request IS NULL THEN
    RAISE EXCEPTION 'Service request not found';
  END IF;

  IF v_service_request.status != 'requested' THEN
    RAISE EXCEPTION 'Service request must be in "requested" status to create a job';
  END IF;

  -- Create job
  INSERT INTO public.jobs (
    service_request_id,
    customer_id,
    professional_id,
    job_status,
    amount_ugx,
    payment_status
  ) VALUES (
    p_service_request_id,
    v_service_request.customer_id,
    v_service_request.professional_id,
    'accepted',
    p_accepted_amount_ugx,
    'pending'
  )
  RETURNING id INTO v_job_id;

  -- Update service request status
  UPDATE public.service_requests
  SET status = 'accepted', responded_at = TIMEZONE('utc'::text, NOW()), updated_at = TIMEZONE('utc'::text, NOW())
  WHERE id = p_service_request_id;

  RETURN QUERY
  SELECT v_job_id, 'accepted'::TEXT, 'accepted'::TEXT;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- VERIFY PROFESSIONAL ELIGIBILITY FOR WITHDRAWAL
-- Checks all prerequisites before allowing a withdrawal
-- ============================================================================

CREATE OR REPLACE FUNCTION verify_withdrawal_eligibility(
  p_professional_id UUID,
  p_requested_amount_ugx DECIMAL
)
RETURNS TABLE(
  is_eligible BOOLEAN,
  reason TEXT,
  available_balance DECIMAL,
  pending_balance DECIMAL
) AS $$
DECLARE
  v_prof_profile RECORD;
  v_wallet RECORD;
  v_is_eligible BOOLEAN := TRUE;
  v_reason TEXT := 'Eligible for withdrawal';
BEGIN
  -- Check professional profile
  SELECT pp.* INTO v_prof_profile
  FROM public.professional_profiles pp
  WHERE pp.id = p_professional_id;

  IF v_prof_profile IS NULL THEN
    RETURN QUERY SELECT FALSE, 'Professional profile not found', 0::DECIMAL, 0::DECIMAL;
    RETURN;
  END IF;

  IF NOT v_prof_profile.is_verified THEN
    RETURN QUERY SELECT FALSE, 'Professional must be verified', 0::DECIMAL, 0::DECIMAL;
    RETURN;
  END IF;

  IF v_prof_profile.verification_status != 'verified' THEN
    RETURN QUERY SELECT FALSE, 'Professional verification status must be verified', 0::DECIMAL, 0::DECIMAL;
    RETURN;
  END IF;

  -- Check wallet
  SELECT pw.* INTO v_wallet
  FROM public.professional_wallet pw
  WHERE pw.professional_id = p_professional_id;

  IF v_wallet IS NULL THEN
    RETURN QUERY SELECT FALSE, 'Professional wallet not found', 0::DECIMAL, 0::DECIMAL;
    RETURN;
  END IF;

  IF p_requested_amount_ugx <= 0 THEN
    RETURN QUERY SELECT FALSE, 'Withdrawal amount must be greater than zero', v_wallet.available_balance_ugx, v_wallet.pending_balance_ugx;
    RETURN;
  END IF;

  IF p_requested_amount_ugx > v_wallet.available_balance_ugx THEN
    RETURN QUERY SELECT FALSE, 'Insufficient available balance', v_wallet.available_balance_ugx, v_wallet.pending_balance_ugx;
    RETURN;
  END IF;

  -- All checks passed
  RETURN QUERY SELECT TRUE, 'Eligible for withdrawal', v_wallet.available_balance_ugx, v_wallet.pending_balance_ugx;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- COMPLETE JOB WORKFLOW
-- Atomically marks job complete and updates associated records
-- ============================================================================

CREATE OR REPLACE FUNCTION complete_job(
  p_job_id UUID
)
RETURNS TABLE(
  job_id UUID,
  job_status TEXT,
  completion_time TIMESTAMP WITH TIME ZONE
) AS $$
DECLARE
  v_job RECORD;
BEGIN
  -- Fetch and lock the job
  SELECT j.* INTO v_job
  FROM public.jobs j
  WHERE j.id = p_job_id
  FOR UPDATE;

  IF v_job IS NULL THEN
    RAISE EXCEPTION 'Job not found';
  END IF;

  IF v_job.job_status NOT IN ('in_progress', 'accepted') THEN
    RAISE EXCEPTION 'Job must be in progress or accepted to complete';
  END IF;

  -- Update job status
  UPDATE public.jobs
  SET
    job_status = 'completed',
    completion_time = TIMEZONE('utc'::text, NOW()),
    updated_at = TIMEZONE('utc'::text, NOW())
  WHERE id = p_job_id;

  -- Update associated service request
  UPDATE public.service_requests
  SET status = 'completed', updated_at = TIMEZONE('utc'::text, NOW())
  WHERE id = v_job.service_request_id;

  RETURN QUERY
  SELECT p_job_id, 'completed'::TEXT, TIMEZONE('utc'::text, NOW());
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- CLEAN UP & INDEXES FOR FUNCTION PERFORMANCE
-- ============================================================================

CREATE INDEX idx_transaction_ledger_professional_status ON public.transaction_ledger(professional_id, status);
CREATE INDEX idx_reviews_professional_flagged ON public.reviews(professional_id, is_flagged);
