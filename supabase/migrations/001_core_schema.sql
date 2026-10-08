-- ============================================================================
-- MUKS CONNECT CORE SCHEMA
-- This is the single source of truth for all financial and operational data.
-- ============================================================================

-- ============================================================================
-- USERS & AUTHENTICATION (via Supabase Auth, extended with profiles)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY DEFAULT auth.uid(),
  email TEXT UNIQUE NOT NULL,
  phone_number TEXT,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('customer', 'technician', 'electrician', 'engineer', 'admin')),
  profile_image_url TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  is_suspended BOOLEAN DEFAULT FALSE,
  suspension_reason TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_users_email ON public.users(email);
CREATE INDEX idx_users_role ON public.users(role);
CREATE INDEX idx_users_is_active ON public.users(is_active);

-- ============================================================================
-- PROFESSIONAL PROFILES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.professional_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
  professional_category TEXT NOT NULL CHECK (professional_category IN ('electrician', 'technician', 'engineer')),
  bio TEXT,
  service_area JSONB DEFAULT '[]'::jsonb, -- Array of location strings or districts
  years_of_experience INTEGER,
  average_rating DECIMAL(3,2) DEFAULT 0.00,
  total_reviews INTEGER DEFAULT 0,
  is_verified BOOLEAN DEFAULT FALSE,
  verification_status TEXT DEFAULT 'not_started' CHECK (
    verification_status IN ('not_started', 'pending', 'under_review', 'requires_action', 'verified', 'rejected', 'expired', 'suspended')
  ),
  verification_expiry_date DATE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_prof_profiles_user_id ON public.professional_profiles(user_id);
CREATE INDEX idx_prof_profiles_category ON public.professional_profiles(professional_category);
CREATE INDEX idx_prof_profiles_verified ON public.professional_profiles(is_verified);
CREATE INDEX idx_prof_profiles_verification_status ON public.professional_profiles(verification_status);

-- ============================================================================
-- CUSTOMER PROFILES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.customer_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
  default_location TEXT,
  default_address TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_customer_profiles_user_id ON public.customer_profiles(user_id);

-- ============================================================================
-- VERIFICATION APPLICATIONS & DOCUMENTS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.verification_applications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  status TEXT DEFAULT 'pending' CHECK (
    status IN ('pending', 'under_review', 'requires_action', 'approved', 'rejected')
  ),
  submitted_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  reviewed_by_admin_id UUID REFERENCES public.users(id),
  reviewed_at TIMESTAMP WITH TIME ZONE,
  admin_notes TEXT,
  rejection_reason TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_verification_applications_professional_id ON public.verification_applications(professional_id);
CREATE INDEX idx_verification_applications_status ON public.verification_applications(status);

-- Document types: national_id, era_permit, erb_registration, degree_certificate, etc.
CREATE TABLE IF NOT EXISTS public.verification_documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  application_id UUID NOT NULL REFERENCES public.verification_applications(id) ON DELETE CASCADE,
  document_type TEXT NOT NULL, -- e.g., 'national_id', 'era_permit', 'erb_registration'
  file_path TEXT NOT NULL, -- Stored in encrypted cloud storage (e.g., Supabase Storage)
  file_size_bytes INTEGER,
  uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  is_verified BOOLEAN DEFAULT FALSE,
  verification_notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_verification_documents_application_id ON public.verification_documents(application_id);
CREATE INDEX idx_verification_documents_document_type ON public.verification_documents(document_type);

-- Audit log for verification actions
CREATE TABLE IF NOT EXISTS public.verification_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  application_id UUID NOT NULL REFERENCES public.verification_applications(id) ON DELETE CASCADE,
  action TEXT NOT NULL, -- e.g., 'submitted', 'approved', 'rejected', 'info_requested'
  admin_id UUID REFERENCES public.users(id),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_verification_audit_log_application_id ON public.verification_audit_log(application_id);

-- ============================================================================
-- SERVICES & CATEGORIES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  category TEXT NOT NULL, -- e.g., 'installation', 'repair', 'maintenance', 'inspection'
  estimated_duration_minutes INTEGER,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_services_category ON public.services(category);
CREATE INDEX idx_services_is_active ON public.services(is_active);

-- Professional-specific service pricing
CREATE TABLE IF NOT EXISTS public.professional_services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES public.services(id) ON DELETE CASCADE,
  price_ugx DECIMAL(10, 2) NOT NULL,
  is_available BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  UNIQUE(professional_id, service_id)
);

CREATE INDEX idx_professional_services_professional_id ON public.professional_services(professional_id);
CREATE INDEX idx_professional_services_service_id ON public.professional_services(service_id);

-- ============================================================================
-- SERVICE REQUESTS & JOBS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.service_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES public.services(id) ON DELETE CASCADE,
  status TEXT DEFAULT 'requested' CHECK (
    status IN ('requested', 'accepted', 'rejected', 'cancelled', 'in_progress', 'completed', 'disputed')
  ),
  description TEXT NOT NULL,
  location TEXT NOT NULL,
  preferred_date_time TIMESTAMP WITH TIME ZONE,
  photos_urls JSONB DEFAULT '[]'::jsonb,
  estimated_amount_ugx DECIMAL(10, 2),
  requested_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  responded_at TIMESTAMP WITH TIME ZONE,
  response_notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_service_requests_customer_id ON public.service_requests(customer_id);
CREATE INDEX idx_service_requests_professional_id ON public.service_requests(professional_id);
CREATE INDEX idx_service_requests_status ON public.service_requests(status);

-- Jobs represent accepted service requests
CREATE TABLE IF NOT EXISTS public.jobs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_request_id UUID NOT NULL UNIQUE REFERENCES public.service_requests(id) ON DELETE CASCADE,
  customer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  job_status TEXT DEFAULT 'accepted' CHECK (
    job_status IN ('accepted', 'in_progress', 'completed', 'cancelled', 'disputed')
  ),
  amount_ugx DECIMAL(10, 2) NOT NULL,
  payment_status TEXT DEFAULT 'pending' CHECK (
    payment_status IN ('pending', 'paid', 'refunded', 'disputed')
  ),
  payment_id UUID REFERENCES public.payments(id),
  start_time TIMESTAMP WITH TIME ZONE,
  completion_time TIMESTAMP WITH TIME ZONE,
  professional_notes TEXT,
  customer_confirmation BOOLEAN DEFAULT FALSE,
  customer_confirmation_time TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_jobs_customer_id ON public.jobs(customer_id);
CREATE INDEX idx_jobs_professional_id ON public.jobs(professional_id);
CREATE INDEX idx_jobs_job_status ON public.jobs(job_status);
CREATE INDEX idx_jobs_payment_status ON public.jobs(payment_status);

-- ============================================================================
-- PAYMENTS (forward reference handled after payments table creation)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id UUID NOT NULL REFERENCES public.jobs(id) ON DELETE CASCADE,
  customer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  amount_ugx DECIMAL(10, 2) NOT NULL,
  currency TEXT DEFAULT 'UGX',
  status TEXT DEFAULT 'pending' CHECK (
    status IN ('pending', 'processing', 'successful', 'failed', 'cancelled', 'refunded', 'reversed')
  ),
  payment_method TEXT, -- 'marzpay', 'bank_transfer', etc.
  provider_transaction_id TEXT UNIQUE, -- MarzPay transaction ID or reference
  provider_response JSONB, -- Full response from MarzPay for audit
  idempotency_key TEXT UNIQUE NOT NULL, -- For idempotency
  initiated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  completed_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_payments_job_id ON public.payments(job_id);
CREATE INDEX idx_payments_customer_id ON public.payments(customer_id);
CREATE INDEX idx_payments_status ON public.payments(status);
CREATE INDEX idx_payments_provider_transaction_id ON public.payments(provider_transaction_id);

-- Fix the forward reference
ALTER TABLE public.jobs ADD CONSTRAINT fk_jobs_payment_id FOREIGN KEY (payment_id) REFERENCES public.payments(id);

-- ============================================================================
-- TRANSACTION LEDGER (immutable record of all money movements)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.transaction_ledger (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_type TEXT NOT NULL CHECK (
    transaction_type IN ('customer_payment', 'professional_earning', 'platform_commission', 'withdrawal', 'refund', 'reversal', 'adjustment')
  ),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  professional_id UUID REFERENCES public.professional_profiles(id) ON DELETE SET NULL,
  job_id UUID REFERENCES public.jobs(id) ON DELETE SET NULL,
  payment_id UUID REFERENCES public.payments(id) ON DELETE SET NULL,
  withdrawal_id UUID REFERENCES public.withdrawals(id) ON DELETE SET NULL,
  amount_ugx DECIMAL(12, 2) NOT NULL,
  currency TEXT DEFAULT 'UGX',
  balance_after_ugx DECIMAL(12, 2) NOT NULL, -- Running balance for audit
  status TEXT DEFAULT 'completed' CHECK (status IN ('pending', 'completed', 'failed', 'reversed')),
  provider TEXT, -- 'marzpay', 'bank', etc.
  provider_reference TEXT, -- MarzPay ref, bank ref, etc.
  metadata JSONB DEFAULT '{}'::jsonb, -- Flexible field for additional context
  notes TEXT,
  created_by_admin_id UUID REFERENCES public.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_transaction_ledger_user_id ON public.transaction_ledger(user_id);
CREATE INDEX idx_transaction_ledger_professional_id ON public.transaction_ledger(professional_id);
CREATE INDEX idx_transaction_ledger_job_id ON public.transaction_ledger(job_id);
CREATE INDEX idx_transaction_ledger_transaction_type ON public.transaction_ledger(transaction_type);
CREATE INDEX idx_transaction_ledger_status ON public.transaction_ledger(status);
CREATE INDEX idx_transaction_ledger_created_at ON public.transaction_ledger(created_at);

-- ============================================================================
-- PROFESSIONAL WALLET (cached balance; ledger is source of truth)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.professional_wallet (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  professional_id UUID NOT NULL UNIQUE REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  total_earned_ugx DECIMAL(12, 2) DEFAULT 0.00,
  platform_commission_ugx DECIMAL(12, 2) DEFAULT 0.00,
  available_balance_ugx DECIMAL(12, 2) DEFAULT 0.00,
  pending_balance_ugx DECIMAL(12, 2) DEFAULT 0.00, -- Earnings from incomplete jobs
  withdrawn_amount_ugx DECIMAL(12, 2) DEFAULT 0.00,
  last_reconciled_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  last_reconciled_by_admin_id UUID REFERENCES public.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_professional_wallet_professional_id ON public.professional_wallet(professional_id);

-- ============================================================================
-- WITHDRAWALS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.withdrawals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  amount_requested_ugx DECIMAL(10, 2) NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (
    status IN ('pending', 'processing', 'completed', 'failed', 'cancelled', 'reversed')
  ),
  withdrawal_method TEXT DEFAULT 'marzpay', -- 'marzpay', 'bank_transfer', etc.
  payout_details JSONB, -- e.g., {account_number, bank_code, account_holder}
  provider_transaction_id TEXT UNIQUE, -- MarzPay payout reference
  provider_response JSONB, -- Full response from MarzPay for audit
  idempotency_key TEXT UNIQUE NOT NULL,
  requested_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  processed_at TIMESTAMP WITH TIME ZONE,
  notes TEXT,
  failed_reason TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_withdrawals_professional_id ON public.withdrawals(professional_id);
CREATE INDEX idx_withdrawals_status ON public.withdrawals(status);
CREATE INDEX idx_withdrawals_requested_at ON public.withdrawals(requested_at);

-- ============================================================================
-- REVIEWS & RATINGS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id UUID NOT NULL UNIQUE REFERENCES public.jobs(id) ON DELETE CASCADE,
  customer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  review_text TEXT,
  is_flagged BOOLEAN DEFAULT FALSE,
  flag_reason TEXT,
  professional_response TEXT,
  professional_response_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_reviews_professional_id ON public.reviews(professional_id);
CREATE INDEX idx_reviews_customer_id ON public.reviews(customer_id);
CREATE INDEX idx_reviews_job_id ON public.reviews(job_id);

-- ============================================================================
-- MESSAGING
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  professional_id UUID NOT NULL REFERENCES public.professional_profiles(id) ON DELETE CASCADE,
  job_id UUID REFERENCES public.jobs(id) ON DELETE SET NULL,
  last_message_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()),
  UNIQUE(customer_id, professional_id)
);

CREATE INDEX idx_conversations_customer_id ON public.conversations(customer_id);
CREATE INDEX idx_conversations_professional_id ON public.conversations(professional_id);

CREATE TABLE IF NOT EXISTS public.messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  message_text TEXT NOT NULL,
  is_read BOOLEAN DEFAULT FALSE,
  read_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_messages_conversation_id ON public.messages(conversation_id);
CREATE INDEX idx_messages_sender_id ON public.messages(sender_id);
CREATE INDEX idx_messages_is_read ON public.messages(is_read);

-- ============================================================================
-- NOTIFICATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  notification_type TEXT NOT NULL, -- e.g., 'registration', 'verification_approved', 'payment_successful', 'withdrawal_failed'
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  related_id UUID, -- e.g., job_id, payment_id, withdrawal_id
  is_read BOOLEAN DEFAULT FALSE,
  read_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_is_read ON public.notifications(is_read);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at);

-- ============================================================================
-- AUDIT & ADMIN ACTIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.admin_action_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  action_type TEXT NOT NULL, -- e.g., 'user_suspended', 'payment_refunded', 'verification_rejected'
  target_user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
  target_resource_type TEXT, -- e.g., 'verification_application', 'job', 'payment'
  target_resource_id UUID,
  action_details TEXT,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);

CREATE INDEX idx_admin_action_log_admin_id ON public.admin_action_log(admin_id);
CREATE INDEX idx_admin_action_log_target_user_id ON public.admin_action_log(target_user_id);
CREATE INDEX idx_admin_action_log_action_type ON public.admin_action_log(action_type);
CREATE INDEX idx_admin_action_log_created_at ON public.admin_action_log(created_at);

-- ============================================================================
-- GRANTS & ROW-LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.professional_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customer_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.verification_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.verification_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.services ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.service_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transaction_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.professional_wallet ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.withdrawals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_action_log ENABLE ROW LEVEL SECURITY;

-- RLS policies (simplified; adjust based on specific requirements)
-- Users can read their own profile
CREATE POLICY "users_read_own" ON public.users FOR SELECT USING (auth.uid() = id);

-- Professionals can read their own profile
CREATE POLICY "prof_profiles_read_own" ON public.professional_profiles FOR SELECT USING (user_id = auth.uid());

-- Customers can read verified professional profiles (limited fields)
CREATE POLICY "prof_profiles_read_verified" ON public.professional_profiles FOR SELECT USING (is_verified = TRUE);

-- Payments: customer can read their own, professional can read related to their jobs
CREATE POLICY "payments_read" ON public.payments FOR SELECT USING (
  customer_id = auth.uid() OR 
  EXISTS (SELECT 1 FROM public.jobs WHERE jobs.id = payments.job_id AND jobs.professional_id = (SELECT id FROM public.professional_profiles WHERE user_id = auth.uid()))
);

-- Withdrawals: professional can read their own
CREATE POLICY "withdrawals_read_own" ON public.withdrawals FOR SELECT USING (
  EXISTS (SELECT 1 FROM public.professional_profiles WHERE id = professional_id AND user_id = auth.uid())
);

-- Wallet: professional can read their own
CREATE POLICY "wallet_read_own" ON public.professional_wallet FOR SELECT USING (
  EXISTS (SELECT 1 FROM public.professional_profiles WHERE id = professional_id AND user_id = auth.uid())
);

-- Notifications: user can read their own
CREATE POLICY "notifications_read_own" ON public.notifications FOR SELECT USING (user_id = auth.uid());

-- ============================================================================
-- INDEXES FOR COMMON QUERIES
-- ============================================================================

CREATE INDEX idx_jobs_created_at ON public.jobs(created_at DESC);
CREATE INDEX idx_service_requests_created_at ON public.service_requests(created_at DESC);
CREATE INDEX idx_payments_created_at ON public.payments(created_at DESC);
CREATE INDEX idx_withdrawals_created_at ON public.withdrawals(created_at DESC);

-- Composite indexes for common queries
CREATE INDEX idx_jobs_professional_status ON public.jobs(professional_id, job_status);
CREATE INDEX idx_jobs_customer_status ON public.jobs(customer_id, job_status);
CREATE INDEX idx_service_requests_professional_status ON public.service_requests(professional_id, status);
CREATE INDEX idx_professional_profiles_category_verified ON public.professional_profiles(professional_category, is_verified);

-- ============================================================================
-- AUTH SYNC TRIGGER
-- Automatically copies users registered via Supabase Auth to public.users
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, full_name, role)
  VALUES (
    new.id,
    new.email,
    COALESCE(new.raw_user_meta_data->>'full_name', 'User'),
    COALESCE(new.raw_user_meta_data->>'role', 'customer')
  );
  
  -- Create corresponding profile depending on selected role
  IF COALESCE(new.raw_user_meta_data->>'role', 'customer') = 'customer' THEN
    INSERT INTO public.customer_profiles (user_id)
    VALUES (new.id)
    ON CONFLICT (user_id) DO NOTHING;
  ELSE
    INSERT INTO public.professional_profiles (user_id, professional_category, verification_status)
    VALUES (
      new.id,
      COALESCE(new.raw_user_meta_data->>'role', 'technician'),
      'not_started'
    )
    ON CONFLICT (user_id) DO NOTHING;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- DONE
-- ============================================================================
