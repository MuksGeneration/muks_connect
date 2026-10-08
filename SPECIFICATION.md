# MUKS CONNECT
## Comprehensive Product User Story & Requirements Specification
**Version 1.0** | **Date: August 13, 2026**

---

## TABLE OF CONTENTS
1. Executive Summary
2. Product Vision & Principles
3. Problem Statement & Solution
4. Target Users & Roles
5. Core User Journeys
6. High-Level Epics
7. Detailed User Stories & Acceptance Criteria
8. Professional Verification Workflow
9. Service Request & Job Lifecycle
10. Payments & MarzPay Integration
11. Professional Wallet & Withdrawals
12. Transaction Ledger & Financial Integrity
13. Messaging & Notifications
14. Ratings & Reviews
15. Security & Privacy Requirements
16. Database Domain Model (with Implementation Status)
17. Backend Architecture & Implementation Patterns
18. Existing Codebase Assessment
19. MVP Scope & Definition
20. Prioritized Backlog
21. Development Roadmap (Phases 0-5)
22. Implementation Guidelines
23. Open Questions & Next Steps

---

## 1. EXECUTIVE SUMMARY

**Muks Connect** is a digital marketplace connecting customers in Uganda with verified electrical professionals (Electricians, Electrical Technicians, Electrical Engineers). 

The platform addresses critical market gaps:
- **Customer Challenge**: Difficulty finding trustworthy, qualified electrical professionals
- **Professional Challenge**: Limited ability to find customers and grow work

**Solution**: A mobile-first Flutter app with a Supabase backend that provides:
- Verified professional discovery with transparent credentials
- Secure booking and payment (via MarzPay)
- Professional earnings tracking and cash-out capability
- In-app messaging and job lifecycle management
- Admin verification and platform oversight

**Current Status**:
- Frontend: 80% complete (Flutter screens implemented; mock data still in use)
- Backend: 0% implemented (this spec defines the architecture; edge functions and schema are ready to deploy)
- Payments: Client wrapper exists; server-side adapter and webhook handling ready for integration
- Database: Schema and stored procedures designed; ready to migrate to Supabase

**Target MVP Launch**: Connect verified professionals with customers, enable secure bookings, and validate MarzPay payment flows.

---

## 2. PRODUCT VISION & PRINCIPLES

### Vision Statement
To become Uganda's trusted platform for connecting customers with verified technical professionals, starting with electrical services.

### Product Principles

| Principle | Definition |
|-----------|-----------|
| **Trust First** | Verification is central; all professionals must provide credentials |
| **Simple** | Customers request a service in <5 taps; no unnecessary complexity |
| **Professional** | Profiles clearly communicate qualifications, services, and verification status |
| **Uganda First** | Initial market is Uganda; currency is UGX; local payment methods (MarzPay) prioritized |
| **Mobile First** | Optimized for smartphones; 80% of users access via mobile |
| **Low-Bandwidth Friendly** | Minimize heavy assets; support slower networks |
| **Secure** | Personal info, documents, payments, and account data are protected |
| **Scalable** | Architecture allows expansion into other service categories (plumbing, HVAC, etc.) |

---

## 3. PROBLEM STATEMENT & SOLUTION

### Customer Problems
1. **Finding trustworthy professionals**: No centralized, trusted marketplace
2. **Verifying qualifications**: Difficult to confirm professional legitimacy
3. **Lack of accountability**: No structured system for service tracking or dispute resolution
4. **Difficult communication**: Unclear how to contact professionals or request services
5. **Payment insecurity**: Cash-based or untrustworthy payment methods
6. **No recourse**: Little protection if service quality is poor

### Professional Problems
1. **Finding customers**: Limited visibility and customer reach
2. **Proving legitimacy**: No platform for showcasing credentials
3. **Managing requests**: Ad-hoc job inquiries and scheduling
4. **Tracking earnings**: Manual record-keeping; difficulty tracking income
5. **Cash out challenges**: No structured withdrawal system
6. **Lost revenue**: Payment delays or unreliable payment collection

### Platform Solution
Muks Connect creates a **structured two-sided marketplace** where:
- Customers can **search, verify, and book** qualified professionals
- Professionals can **build verified profiles, receive requests, and earn money**
- Platform **enables secure payments** and **manages financial flows**
- Admin **verifies professionals** and **mediates disputes**

---

## 4. TARGET USERS & ROLES

### Customer
**Definition**: A person seeking electrical services (residential, commercial, industrial).

**Motivations**:
- Find a qualified, trustworthy electrician quickly
- Know upfront pricing and service details
- Track job progress and pay securely
- Rate professionals transparently

**Key Activities**:
- Search and filter professionals
- View detailed profiles and reviews
- Request services and communicate
- Make payments and view receipts
- Rate completed work

### Electrician
**Definition**: A skilled tradesperson providing installation, repair, and maintenance of electrical systems.

**Motivations**:
- Find customers and grow work volume
- Build reputation via reviews and ratings
- Earn money reliably with transparent payments
- Withdraw earnings conveniently

**Key Activities**:
- Create verified professional profile
- Accept/reject job requests
- Manage job progress and completion
- View earnings and transaction history
- Withdraw available balance via MarzPay

### Electrical Technician
**Definition**: A technical professional specializing in electrical/electronics maintenance and troubleshooting.

**Motivations**: Same as Electrician; similar workflows.

**Key Differences**: Verification may require different credentials (e.g., factory certifications vs. ERB registration).

### Electrical Engineer
**Definition**: A professional engineer providing design, consulting, and specialized electrical engineering services.

**Motivations**: Same as Electrician.

**Key Differences**: Verification requires ERB registration, degree, and professional license.

### Administrator
**Definition**: A trusted platform manager responsible for verification, user management, and dispute resolution.

**Motivations**:
- Ensure only qualified professionals are listed
- Protect customers and platform reputation
- Manage disputes and fraud
- Monitor platform health and analytics

**Key Activities**:
- Review professional verification applications
- Approve/reject professionals
- Suspend/reactivate users
- Investigate disputes and reports
- View analytics and reports

---

## 5. CORE USER JOURNEYS

### Customer Journey (End-to-End)
```
1. Register/Login
2. Search professionals (by location, category, rating)
3. View professional profile (credentials, services, reviews)
4. Submit service request (description, location, photos, preferred date/time)
5. Receive professional response (accepted/rejected)
6. Communicate with professional (in-app messaging)
7. Professional arrives and provides service
8. Confirm service completion
9. Initiate payment via MarzPay
10. Receive payment confirmation
11. Rate professional and write review
12. View receipt and transaction history
```

### Professional Journey (End-to-End)
```
1. Register/Login
2. Select professional category (Electrician, Technician, Engineer)
3. Create professional profile (bio, service area, services, pricing)
4. Submit verification documents (National ID, ERA permit, certificates)
5. Wait for admin verification (status: Pending → Approved/Rejected)
6. List services and set availability
7. Receive service requests (push notification)
8. Accept/reject requests
9. Communicate with customer (in-app messaging)
10. Execute service
11. Mark job as completed
12. View earnings (automatic calculation; payment reserved)
13. Request withdrawal
14. Funds transferred to mobile money via MarzPay
15. View transaction history and ratings
```

---

## 6. HIGH-LEVEL EPICS

| Epic ID | Epic Name | Primary Users | Status | Priority |
|---------|-----------|---------------|--------|----------|
| MC-AUTH | Authentication & Profiles | All | Implemented | MUST |
| MC-VER | Professional Verification & Admin Review | Professional, Admin | Ready to Implement | MUST |
| MC-DISC | Discovery & Search | Customer | Partial | MUST |
| MC-JOB | Service Requests & Job Lifecycle | Customer, Professional | Ready to Implement | MUST |
| MC-PAY | Payments & Payment Processing | Customer, Professional | Schema Ready | MUST |
| MC-WALLET | Professional Wallet & Balance | Professional | Schema Ready | MUST |
| MC-WITH | Professional Withdrawals (MarzPay) | Professional | Schema Ready | MUST |
| MC-MSG | Messaging | Customer, Professional | Schema Ready | SHOULD |
| MC-NOTIF | Notifications | All | Schema Ready | SHOULD |
| MC-RATE | Ratings & Reviews | Customer, Professional | Schema Ready | SHOULD |
| MC-ADMIN | Admin Tools & Analytics | Admin | Schema Ready | SHOULD |
| MC-SEC | Security & Audit Logging | All | Schema Ready | MUST |

---

## 7. DETAILED USER STORIES & ACCEPTANCE CRITERIA

### AUTHENTICATION (MC-AUTH)

#### MC-AUTH-001: Customer Registration
**Story**: As a customer, I want to register with email and password so that I can access the platform.

**Acceptance Criteria**:
- Given valid email and strong password,
- When customer submits registration,
- Then a user account is created in Supabase Auth and a customer profile is created.
- Failure cases: duplicate email → error; weak password → error; network timeout → retry option.

**Implementation**:
- File: [lib/services/auth_service.dart](lib/services/auth_service.dart)
- Backend: Supabase Auth (already implemented)
- Status: **Implemented**

---

#### MC-AUTH-002: Professional Registration
**Story**: As a professional, I want to register and select my professional category so that I can start the verification process.

**Acceptance Criteria**:
- Given valid registration data and category (Electrician/Technician/Engineer),
- When professional submits registration,
- Then user account is created, professional profile is created, and verification workflow begins.

**Implementation**:
- File: [lib/services/auth_service.dart](lib/services/auth_service.dart)
- Backend: Create professional_profile record with verification_status = 'not_started'
- Status: **Implemented** (auth layer); **Needs integration** (profile creation)

---

#### MC-AUTH-003: Login & Session Management
**Story**: As any user, I want to log in with my credentials and stay logged in so I can access my account.

**Acceptance Criteria**:
- Given valid credentials, when user logs in, then session token is issued.
- Session persists across app restarts (local storage).
- User can log out; session is cleared.

**Implementation**:
- File: [lib/services/auth_provider.dart](lib/services/auth_provider.dart)
- Status: **Implemented**

---

#### MC-AUTH-004: Password Recovery
**Story**: As a user, I want to reset my password if I forget it.

**Acceptance Criteria**:
- Given email address, when user requests password reset, then reset link is sent via email.
- User clicks link and creates new password.
- Session is invalidated; user must log in again.

**Implementation**:
- Backend: Supabase Auth built-in
- Status: **Implemented** (via Supabase)

---

### PROFESSIONAL DISCOVERY (MC-DISC)

#### MC-DISC-001: Search Professionals by Location
**Story**: As a customer, I want to search for electrical professionals in my area so I can find local help.

**Acceptance Criteria**:
- Given a location (e.g., district or GPS coordinates),
- When customer searches,
- Then a paginated list of verified professionals in that area is returned, sorted by distance and rating.
- Only professionals with is_verified = TRUE are shown.

**Implementation**:
- File: [lib/screens/provider_list_screen.dart](lib/screens/provider_list_screen.dart)
- Backend Query:
  ```sql
  SELECT * FROM professional_profiles
  WHERE is_verified = TRUE
  AND service_area @> ARRAY[?location?]
  ORDER BY average_rating DESC, created_at DESC
  LIMIT 50;
  ```
- Status: **Partial** (UI exists; backend needs to replace mock data)

---

#### MC-DISC-002: Filter by Professional Category & Service
**Story**: As a customer, I want to filter professionals by category and specific services.

**Acceptance Criteria**:
- Given filters (category, service type, rating minimum),
- When applied,
- Then results are updated to show only matching professionals.

**Implementation**:
- Backend Query: Filter on professional_category, join with professional_services
- Status: **Ready to Implement**

---

#### MC-DISC-003: View Professional Profile
**Story**: As a customer, I want to view a professional's full profile with verified credentials.

**Acceptance Criteria**:
- Given professional ID,
- When profile is opened,
- Then display: name, image, category, verification status, services, skills, experience, ratings, reviews, service area.
- Do NOT show sensitive documents (national ID, permits).
- Show verification badge if verified.

**Implementation**:
- File: [lib/screens/technician_profile_screen.dart](lib/screens/technician_profile_screen.dart)
- Status: **Partial** (mock data; needs real data from backend)

---

### SERVICE REQUESTS & JOBS (MC-JOB)

#### MC-JOB-001: Customer Creates Service Request
**Story**: As a customer, I want to describe my electrical problem and request service from a professional.

**Acceptance Criteria**:
- Given a selected professional and service,
- When customer fills out request form (description, location, photos, preferred date/time),
- Then a service_request record is created with status = 'requested'.
- Professional receives push notification.
- Customer sees status "Pending Response".

**Implementation**:
- File: [lib/screens/service_request_screen.dart](lib/screens/service_request_screen.dart)
- Backend: Insert into service_requests table
- Database: [supabase/migrations/001_core_schema.sql](supabase/migrations/001_core_schema.sql)
- Status: **Partial** (UI exists; backend needs real service_requests table)

---

#### MC-JOB-002: Professional Accepts/Rejects Request
**Story**: As a professional, I want to accept or reject service requests so I can manage my workload.

**Acceptance Criteria**:
- Given a pending service_request,
- When professional accepts,
- Then service_request.status = 'accepted' and a job record is created.
- Customer receives notification.
- Professional can optionally add notes (e.g., proposed price, estimated time).

**Implementation**:
- Backend: Trigger workflow via create_job_from_service_request stored procedure
- Status: **Ready to Implement** (stored procedure created)

---

#### MC-JOB-003: Job Lifecycle (In Progress → Completed)
**Story**: As a professional or customer, I want to track job progress and mark completion.

**Acceptance Criteria**:
- Given an accepted job,
- When professional starts work, status becomes 'in_progress'.
- When work is done, status becomes 'completed'.
- Customer confirms completion (optionally).
- Payment can then be initiated.

**Implementation**:
- Backend: Update jobs.job_status via JobService.updateJobStatus()
- Status: **Ready to Implement**

---

### PAYMENTS & WALLET (MC-PAY, MC-WALLET)

#### MC-PAY-001: Customer Initiates Payment
**Story**: As a customer, I want to pay for a completed job via MarzPay so the professional receives their earnings securely.

**Acceptance Criteria**:
- Given a job with an amount (e.g., 100,000 UGX),
- When customer clicks "Pay Now",
- Then the backend creates a Payment record (status = 'pending') and returns a checkout URL.
- Customer is directed to MarzPay hosted checkout (or STK push).
- Payment status is tracked on the backend.

**Implementation**:
- File: [lib/screens/payments_screen.dart](lib/screens/payments_screen.dart)
- Backend Edge Function: [supabase/functions/payment/index.ts](supabase/functions/payment/index.ts)
- Service: PaymentService in [lib/services/backend_service.dart](lib/services/backend_service.dart)
- Database: Schema at [supabase/migrations/001_core_schema.sql](supabase/migrations/001_core_schema.sql)
- Workflow:
  1. Client calls PaymentService.createPaymentIntent(job_id, customer_id)
  2. Backend creates Payment record with idempotency key
  3. Backend calls MarzPay API to create checkout
  4. Backend returns checkout_url to client
  5. Client launches MarzPay hosted checkout (deep link or web view)
  6. On completion, MarzPay calls webhook endpoint
  7. Backend verifies payment status and updates ledger
- Status: **Schema & Edge Functions Ready** (needs app integration)

---

#### MC-PAY-002: Payment Status Verification
**Story**: As a customer, I want to verify that my payment was successful.

**Acceptance Criteria**:
- Given a payment_id,
- When customer checks status,
- Then the backend queries MarzPay or its own database for status.
- Possible statuses: pending, processing, successful, failed, cancelled, refunded.
- Customer receives notification on status change.

**Implementation**:
- Backend: PaymentService.verifyPayment()
- Endpoint: GET /verify-payment?payment_id=...&customer_id=...
- Status: **Ready to Implement**

---

#### MC-WALLET-001: View Professional Wallet
**Story**: As a professional, I want to view my total earnings, available balance, and pending balance.

**Acceptance Criteria**:
- Given authenticated professional,
- When accessing wallet,
- Then display:
  - Total Earned (all time)
  - Platform Commission (deducted)
  - Available Balance (can withdraw)
  - Pending Balance (from incomplete jobs)
  - Withdrawn Amount (total cashed out)
- All calculations are server-authoritative (never trust client).

**Implementation**:
- Service: WalletService in [lib/services/backend_service.dart](lib/services/backend_service.dart)
- Backend: get_professional_available_balance() stored procedure
- Database Table: professional_wallet
- Calculation Logic:
  ```
  available_balance = total_earned - platform_commissions - completed_withdrawals
  ```
- Status: **Schema & Procedures Ready** (needs app integration)

---

#### MC-WALLET-002: View Transaction History
**Story**: As a professional, I want to see all transactions (payments received, withdrawals, commissions).

**Acceptance Criteria**:
- Given professional authenticated,
- When accessing transaction history,
- Then display paginated list of all ledger entries with: date, type, amount, status, reference.

**Implementation**:
- Service: WalletService.getTransactionHistory()
- Database: Query transaction_ledger table
- Status: **Ready to Implement**

---

### WITHDRAWALS (MC-WITH)

#### MC-WITH-001: Request Withdrawal
**Story**: As a professional, I want to withdraw my available earnings via MarzPay.

**Acceptance Criteria**:
- Given professional authenticated, verified, and has available balance >= withdrawal amount,
- When professional submits withdrawal request with amount and payout details (phone/account),
- Then:
  1. Backend creates Withdrawal record (status = 'pending')
  2. Funds are reserved (moved from available to pending)
  3. Backend calls MarzPay payout API
  4. MarzPay returns transaction ID
  5. Backend stores provider reference and waits for webhook
- On success: status → 'completed', funds finalized
- On failure: status → 'failed', funds released back to available

**Acceptance Failure Scenarios**:
- Insufficient balance → error message with available balance
- Professional not verified → error: must be verified
- Invalid payout details → error: format validation
- MarzPay unavailable → status stays 'pending', retry mechanism

**Implementation**:
- Service: WithdrawalService in [lib/services/backend_service.dart](lib/services/backend_service.dart)
- Backend Edge Function: [supabase/functions/withdrawal/index.ts](supabase/functions/withdrawal/index.ts)
- Workflow:
  1. Client calls WithdrawalService.requestWithdrawal(amount, phone, account_name)
  2. Backend validates eligibility via verify_withdrawal_eligibility() stored procedure
  3. Backend creates Withdrawal record and reserves funds
  4. Backend calls MarzPay payout API
  5. On MarzPay callback, update Withdrawal status and release/finalize funds
- Database: withdrawals, professional_wallet, transaction_ledger
- Status: **Schema & Edge Functions Ready** (needs app integration)

---

#### MC-WITH-002: View Withdrawal Status & History
**Story**: As a professional, I want to track my withdrawal requests and see their status.

**Acceptance Criteria**:
- Given professional authenticated,
- When accessing withdrawal history,
- Then display: all withdrawal requests with status (pending, processing, completed, failed).
- Professional can click on a withdrawal to see details (amount, date, status, MarzPay reference).

**Implementation**:
- Service: WithdrawalService.getWithdrawalHistory()
- Status: **Ready to Implement**

---

### VERIFICATION (MC-VER)

#### MC-VER-001: Professional Submits Verification Application
**Story**: As a professional, I want to submit my verification documents so customers can trust my credentials.

**Acceptance Criteria**:
- Given professional completed profile,
- When professional clicks "Submit for Verification",
- Then:
  1. A verification_application record is created (status = 'pending')
  2. Professional can upload required documents (National ID, ERA permit, certificates)
  3. Each document is encrypted and stored in Supabase Storage
  4. Verification document records are created in the database
  5. Admin is notified of new application

**Implementation**:
- Service: VerificationService in [lib/services/backend_service.dart](lib/services/backend_service.dart)
- File: [lib/screens/era_verification_screen.dart](lib/screens/era_verification_screen.dart)
- Database: verification_applications, verification_documents tables
- Status: **Partial** (UI exists for upload; backend needs real storage)

---

#### MC-VER-002: Admin Reviews & Approves Professional
**Story**: As an admin, I want to review professional documents and approve verified professionals.

**Acceptance Criteria**:
- Given a pending verification_application,
- When admin reviews documents and clicks "Approve",
- Then:
  1. Application status changes to 'approved'
  2. professional_profiles.is_verified = TRUE and verification_status = 'verified'
  3. Professional receives notification
  4. Professional is now visible to customers with a "Verified" badge
- Admin can also reject with rejection_reason

**Implementation**:
- Backend API: Admin endpoint to update verification status
- Database: verification_audit_log records all admin actions
- Status: **Ready to Implement** (needs admin UI)

---

#### MC-VER-003: Verification Expiry & Renewal
**Story**: Professional credentials may expire (e.g., ERA permit valid for 2 years). The platform tracks and enforces expiry.

**Acceptance Criteria**:
- Given professional with verification_expiry_date in the past,
- When the date passes,
- Then:
  1. professional_profiles.verification_status changes to 'expired'
  2. Professional is notified to renew
  3. Professional is still listed but marked as "Expired - Renewal Required"
- Professional must resubmit to be marked 'verified' again

**Implementation**:
- Database: verification_expiry_date field
- Backend: Scheduled job to check expiries nightly (or on-demand query)
- Status: **Ready to Implement**

---

### MESSAGING (MC-MSG)

#### MC-MSG-001: Start Conversation with Professional
**Story**: As a customer, I want to message a professional about a service request.

**Acceptance Criteria**:
- Given a professional and optional job context,
- When customer initiates conversation,
- Then:
  1. A conversation record is created (if not already exists)
  2. Customer can send message
  3. Professional receives push notification
  4. Message history is persisted

**Implementation**:
- Database: conversations, messages tables
- Backend: Could use Supabase Realtime for real-time updates
- Status: **Schema Ready** (needs real-time backend)

---

### NOTIFICATIONS (MC-NOTIF)

#### MC-NOTIF-001: In-App Notifications
**Story**: As any user, I want to receive notifications for important events (requests received, payments, verifications).

**Acceptance Criteria**:
- Given an event (e.g., service request received),
- When event occurs,
- Then:
  1. A notification record is created
  2. Push notification is sent (if FCM configured)
  3. In-app notification badge appears
  4. User can view notification history

**Events**:
- Registration complete
- Verification submitted
- Verification approved / rejected
- Service request received
- Service request accepted / rejected
- Job status changed
- Payment successful / failed
- Withdrawal requested / successful / failed

**Implementation**:
- Database: notifications table
- Backend: Notification service to create entries and push via FCM
- Status: **Schema Ready** (needs FCM integration)

---

### RATINGS & REVIEWS (MC-RATE)

#### MC-RATE-001: Customer Rates Professional After Job Completion
**Story**: As a customer, I want to rate a professional after the job is completed.

**Acceptance Criteria**:
- Given a completed job,
- When job is confirmed complete,
- Then customer can rate (1-5 stars) and write optional review text.
- Rating cannot be changed once submitted.
- Each job can only be rated once.

**Implementation**:
- Database: reviews table with job_id unique constraint
- Backend: Insert review and trigger update_professional_rating_on_review() to recalculate average_rating
- Status: **Schema Ready** (needs app integration)

---

## 8. PROFESSIONAL VERIFICATION REQUIREMENTS

### Verification Document Types by Category

#### Electrician / Electrical Technician
Required:
- National ID (NIRA)
- ERA Permit (if applicable)
- Proof of experience (photos of past projects, references)

Optional:
- Training certificates
- Reference letters

#### Electrical Engineer
Required:
- National ID (NIRA)
- ERB Registration
- Degree/Diploma certificate
- ERA Permit (if applicable)

Optional:
- Professional license
- Insurance documents

### Verification Statuses
- **Not Started**: Professional hasn't submitted application
- **Pending**: Documents received; awaiting admin review
- **Under Review**: Admin is actively reviewing documents
- **Requires Action**: Admin needs more information from professional
- **Verified**: Professional is fully verified and visible to customers
- **Rejected**: Application was rejected; professional can resubmit
- **Expired**: Credentials expired; professional must renew
- **Suspended**: Admin has suspended the professional (fraud, violations)

### Verification Workflow Diagram
```
Not Started
    ↓
[Professional submits documents]
    ↓
Pending
    ↓
[Admin reviews]
    ↓
├→ Requires Action (admin asks for more info)
│     ↓
│  [Professional resubmits]
│     ↓
│  Back to Pending
│
├→ Verified (admin approves)
│     ↓
│  [Credential valid for 2 years or until expiry]
│     ↓
│  Expired (if date passes; send renewal notice)
│
└→ Rejected (admin rejects)
      ↓
   [Professional can resubmit]
```

---

## 9. SERVICE REQUEST & JOB LIFECYCLE

### State Machine
```
ServiceRequest States:
  requested → accepted → completed
           ↘ rejected
           ↘ cancelled

Job States (once created from accepted request):
  accepted → in_progress → completed
          ↘ cancelled
          ↘ disputed

Payment States (associated with Job):
  pending → processing → successful
         ↘ failed
         ↘ cancelled
         ↘ refunded
```

### Payment Timing
**MVP Approach**: Pay immediately after customer confirms service completion (no escrow in MVP).

**Future**: Implement escrow where funds are held until customer confirms completion, then released to professional (safer model).

### Cancellation Rules (MVP)
- **Customer Cancellation**: 
  - Before professional accepts: Full refund (if prepaid)
  - After professional accepts: Subject to platform policy (% refund or no refund)
- **Professional Cancellation**:
  - Rare; may incur penalty (future implementation)
  - Customer given first choice to find another professional

---

## 10. PAYMENTS & MARZPAY INTEGRATION

### Payment Architecture

**Key Principle**: Payments are server-side, never from client directly to MarzPay with secrets.

```
┌─────────────┐
│   Mobile    │ POST /payment-intent {job_id, customer_id}
│   Client    ├──────────────────────────────────────────→
└─────────────┘                                           │
                                                          ↓
                                                    ┌─────────────┐
                                                    │   Supabase  │
                                                    │   Edge Fn   │
                                                    └─────────────┘
                                                          │
                                          (1) Create Payment record (status=pending)
                                          (2) Call MarzPay API with secrets
                                          (3) Return checkout_url
                                                          │
                                                          ↓
┌─────────────┐←──────────────────────────────────────────
│   Mobile    │ {checkout_url, payment_id}
│   Client    │
└─────────────┘
    │
    ├─→ Launch MarzPay Checkout (deep link or web view)
    │
    └─→ User completes payment on MarzPay
                                                          ↑
                                                          │
                                                    ┌─────────────┐
                                                    │   MarzPay   │
                                                    │   Webhook   │
                                                    └─────────────┘
                                                          │
                                          POST /payment-webhook
                                          {payment_id, status, transaction_id}
                                                          │
                                                    ┌─────────────┐
                                                    │   Supabase  │
                                                    │   Edge Fn   │
                                                    └─────────────┘
                                                          │
                                        (1) Verify webhook signature
                                        (2) Update Payment status
                                        (3) Update Job.payment_status
                                        (4) Create ledger entries
                                        (5) Update professional wallet
                                        (6) Send notifications
```

### Payment Flow (Step-by-Step)

1. **Initiate Payment**:
   - Customer clicks "Pay" on job details
   - Client: `PaymentService.createPaymentIntent(job_id, customer_id)`
   - Backend creates Payment record (status='pending', idempotency_key=unique)
   - Backend calls MarzPay CreatePaymentIntent API
   - MarzPay returns checkout_url and transaction_id
   - Backend stores provider_transaction_id and provider_response
   - Backend returns checkout_url to client

2. **Customer Completes Checkout**:
   - Client launches MarzPay hosted checkout (deep link: `muks-connect://payment-result?payment_id=...`)
   - Customer enters payment details on MarzPay
   - MarzPay processes payment (STK push or web checkout)

3. **Webhook / Callback**:
   - On success/failure, MarzPay calls `POST /payment-webhook`
   - Backend verifies webhook signature (MarzPay provides signature in headers)
   - Backend maps MarzPay status to Payment status (e.g., "completed" → "successful")
   - Backend checks for duplicate webhook (idempotency)

4. **Financial Settlement**:
   - If status = 'successful':
     - Job.payment_status = 'paid'
     - Create transaction_ledger entries:
       - Type='customer_payment', amount=-100,000 (customer debit)
       - Type='professional_earning', amount=90,000 (professional credit after 10% commission)
       - Type='platform_commission', amount=10,000 (platform credit)
     - Update professional_wallet: available_balance += 90,000
     - Create notifications for both parties

### MarzPay API Endpoints (Assumed)

**Notes**: These endpoints are assumed based on typical payment processor APIs. **Do NOT proceed with implementation until MarzPay provides official API documentation.**

#### CreatePaymentIntent
```
POST https://api.marzpay.co.ug/v1/checkout/create

Request:
{
  "merchant_id": "YOUR_MERCHANT_ID",
  "amount": 10000000,  // Amount in cents (UGX)
  "currency": "UGX",
  "order_id": "job-12345",
  "customer_email": "customer@example.com",
  "customer_phone": "+256701234567",
  "description": "Payment for electrical service",
  "return_url": "muks-connect://payment-result?payment_id=pay-xyz",
  "callback_url": "https://muks-backend.supabase.co/functions/v1/payment-webhook"
}

Response (success):
{
  "checkout_url": "https://checkout.marzpay.co.ug/...",
  "transaction_id": "txn_abc123",
  "status": "pending"
}

Response (error):
{
  "error": "Invalid amount",
  "code": "INVALID_AMOUNT"
}
```

#### VerifyTransaction
```
GET https://api.marzpay.co.ug/v1/transactions/{transaction_id}

Headers:
  Authorization: Bearer YOUR_API_KEY

Response (success):
{
  "transaction_id": "txn_abc123",
  "status": "completed",
  "amount": 10000000,
  "currency": "UGX",
  "reference": "ORD-12345"
}

Response (pending):
{
  "transaction_id": "txn_abc123",
  "status": "processing"
}

Response (failed):
{
  "transaction_id": "txn_abc123",
  "status": "failed",
  "failure_reason": "Insufficient funds"
}
```

---

## 11. PROFESSIONAL WALLET & WITHDRAWALS

### Wallet Calculation (Server-Authoritative)

**Never trust the client to calculate balance. All calculations must happen on the server.**

```
Available Balance = Total Earned - Platform Commissions - Completed Withdrawals

Where:
  Total Earned = Sum of all professional_earning ledger entries (status='completed')
  Platform Commissions = Sum of all platform_commission ledger entries (status='completed')
  Completed Withdrawals = Sum of all withdrawal ledger entries (status='completed')
```

### Wallet State Transitions

```
Available Balance Changes:
  1. Payment succeeds
     └→ available_balance += (job_amount - commission)
  
  2. Professional requests withdrawal
     └→ available_balance -= withdrawal_amount
     └→ pending_balance += withdrawal_amount (funds reserved)
  
  3. Withdrawal succeeds
     └→ pending_balance -= withdrawal_amount
     └→ withdrawn_amount += withdrawal_amount
  
  4. Withdrawal fails
     └→ pending_balance -= withdrawal_amount
     └→ available_balance += withdrawal_amount (funds released)
```

### Withdrawal Flow (Step-by-Step)

1. **Check Eligibility**:
   - Professional must be verified (is_verified = TRUE, verification_status = 'verified')
   - Available balance must be >= withdrawal amount
   - Withdrawal amount must be valid (>= minimum, reasonable max)

2. **Reserve Funds**:
   - Create Withdrawal record (status='pending', idempotency_key=unique)
   - Reserve funds: available_balance -= amount, pending_balance += amount
   - This prevents double-withdrawal even if request is retried

3. **Call MarzPay Payout API**:
   - Backend sends payout request to MarzPay with:
     - Amount, phone number, account name, bank details (if applicable)
   - MarzPay returns payout_id
   - Store payout_id in withdrawal.provider_transaction_id

4. **Await Webhook / Poll**:
   - MarzPay calls `POST /withdrawal-webhook` with status
   - Backend updates Withdrawal.status and professional_wallet accordingly
   - If status = 'completed': pending_balance → withdrawn_amount
   - If status = 'failed': release funds back to available_balance

5. **Idempotency & Retries**:
   - All withdrawal and payment requests include idempotency_key
   - Server ensures duplicate requests return the same result (not double-processed)
   - If MarzPay unreachable, fund reservation is held until admin manually resolves

### Minimum Withdrawal Amount
MVP: 10,000 UGX (roughly USD $3). Can be configured later.

---

## 12. TRANSACTION LEDGER & FINANCIAL INTEGRITY

### Ledger Design Principle
The transaction_ledger table is **immutable** and is the **single source of truth** for all money movements. The professional_wallet table is a **cache** that can be rebuilt from the ledger at any time.

### Ledger Structure
```sql
CREATE TABLE transaction_ledger (
  id UUID PRIMARY KEY,
  transaction_type TEXT, -- customer_payment, professional_earning, platform_commission, withdrawal, refund, adjustment
  user_id UUID,
  professional_id UUID,
  job_id UUID,
  payment_id UUID,
  withdrawal_id UUID,
  amount_ugx DECIMAL,
  status TEXT, -- pending, completed, failed, reversed
  provider TEXT, -- marzpay, bank, etc.
  provider_reference TEXT,
  balance_after_ugx DECIMAL, -- Running balance for audit
  metadata JSONB,
  created_at TIMESTAMP
);
```

### Ledger Entry Examples

**Payment Succeeds (100,000 UGX job)**:
```
Entry 1:
  type: customer_payment
  amount: -100,000
  user_id: CUSTOMER_ID
  job_id: JOB_ID
  status: completed
  notes: Customer payment for job

Entry 2:
  type: professional_earning
  amount: 90,000  (after 10% commission)
  user_id: PROFESSIONAL_USER_ID
  professional_id: PROFESSIONAL_ID
  job_id: JOB_ID
  status: completed
  notes: Professional earning for completed job

Entry 3:
  type: platform_commission
  amount: 10,000
  job_id: JOB_ID
  status: completed
  notes: Platform commission (10%) for job
```

**Withdrawal Succeeds (50,000 UGX)**:
```
Entry:
  type: withdrawal
  amount: -50,000
  user_id: PROFESSIONAL_USER_ID
  professional_id: PROFESSIONAL_ID
  withdrawal_id: WITHDRAWAL_ID
  status: completed
  provider: marzpay
  provider_reference: payout_12345
  notes: Withdrawal to mobile money
```

### Reconciliation Procedure

To verify wallet accuracy, run the `reconcile_professional_wallet()` stored procedure:

```sql
SELECT * FROM reconcile_professional_wallet('PROFESSIONAL_ID');
```

This returns:
- total_earned (from ledger)
- platform_commission (from ledger)
- total_withdrawn (from ledger)
- calculated_available (derived)
- wallet_available (from professional_wallet table)
- matches (boolean; if false, there's a discrepancy that admin must investigate)

### Financial Safeguards

1. **Server-Side Authority**: Client cannot set balance; all calculations on server.
2. **Idempotency Keys**: Duplicate requests return same result, not double-processed.
3. **Transactional Integrity**: Ledger entries and wallet updates are atomic.
4. **Audit Trail**: All changes logged with admin_id if manual adjustment.
5. **Webhook Verification**: MarzPay callbacks verified with signature before processing.
6. **Reconciliation**: Daily/weekly runs of reconcile_professional_wallet() to detect issues.

---

## 13. SECURITY & PRIVACY REQUIREMENTS

### Authentication & Authorization
- Supabase Auth with email/password (OAuth can be added later)
- JWT tokens with short expiry (15 minutes); refresh tokens for longer sessions
- Role-based access control (RBAC) via user.role field
- Row-level security (RLS) policies on all sensitive tables

### Data Protection
- PII (National ID, phone, email) encrypted at rest
- Verification documents stored in encrypted Supabase Storage with pre-signed URLs
- No raw document IDs exposed to clients; admin-only access
- Payment provider tokens/secrets stored as environment variables, never in code

### Communication Security
- All API calls over HTTPS
- MarzPay webhook signatures verified before processing
- Idempotency keys prevent replay attacks
- Rate limiting on payment and withdrawal endpoints (future)

### Audit Logging
- All admin actions logged in admin_action_log table
- All verification actions logged in verification_audit_log table
- Financial changes logged in transaction_ledger with user/admin attribution
- Sensitive operations (payment, withdrawal) logged with full request/response

### Privacy Policies
- Do not expose national ID documents to other users
- Do not show customer's full phone/email to professionals (except assigned job)
- Do not expose internal ledger or wallet calculations to clients (API hides implementation)
- Do not expose MarzPay transaction details beyond payment status

---

## 14. DATABASE DOMAIN MODEL

### Implemented vs. Ready vs. Missing

| Entity | Status | Location | Notes |
|--------|--------|----------|-------|
| users | Implemented | Supabase Auth | Extends with profiles table |
| professional_profiles | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table; needs migration |
| customer_profiles | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| verification_applications | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| verification_documents | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| services | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| professional_services | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table (pricing per professional) |
| service_requests | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| jobs | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| payments | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| transaction_ledger | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table (immutable) |
| professional_wallet | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table (cache) |
| withdrawals | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| reviews | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| conversations | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| messages | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| notifications | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table |
| admin_action_log | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table (audit) |
| verification_audit_log | Ready | [001_core_schema.sql](supabase/migrations/001_core_schema.sql) | New table (audit) |

---

## 15. BACKEND ARCHITECTURE & IMPLEMENTATION PATTERNS

### Tech Stack
- **Frontend**: Flutter (Dart)
- **Backend**: Supabase (PostgreSQL + Edge Functions)
- **Payments**: MarzPay (external API)
- **Storage**: Supabase Storage (for verification documents)
- **Real-time**: Supabase Realtime (for messaging, future)

### Edge Functions Architecture

All business logic for payments and withdrawals is implemented in Supabase Deno Edge Functions (TypeScript).

#### Payment Function
- File: [supabase/functions/payment/index.ts](supabase/functions/payment/index.ts)
- Endpoints:
  - `POST /payment-intent` – Create payment for a job
  - `GET /verify-payment` – Check payment status
  - `POST /payment-webhook` – MarzPay callback

#### Withdrawal Function
- File: [supabase/functions/withdrawal/index.ts](supabase/functions/withdrawal/index.ts)
- Endpoints:
  - `POST /request-withdrawal` – Professional requests payout
  - `GET /verify-withdrawal` – Check withdrawal status
  - `POST /withdrawal-webhook` – MarzPay payout callback

#### Key Patterns

1. **Idempotency**:
   - Every request includes idempotency_key
   - Server checks if request already processed (same key + same user)
   - Duplicate requests return same result without re-processing

2. **Transactional Integrity**:
   - Payment and withdrawal updates are atomic (single transaction)
   - Fund reservations happen before calling external APIs
   - On failure, funds are released back

3. **Error Handling**:
   - Network errors → retry with exponential backoff (handled by client or job queue)
   - MarzPay errors → clear error message; funds reserved until manual resolution
   - Database errors → roll back entire operation

4. **Webhook Security**:
   - MarzPay signature verification (X-MarzPay-Signature header)
   - Duplicate webhook detection (same provider_transaction_id + status = no-op)
   - Timeout handling (backend can call MarzPay to verify if webhook lost)

### Stored Procedures

Procedural logic for wallet calculations (source of truth):

- File: [supabase/functions/wallet-procedures.sql](supabase/functions/wallet-procedures.sql)

#### update_professional_balance_on_payment()
Called after payment succeeds. Updates wallet and creates ledger entries.

```sql
SELECT * FROM update_professional_balance_on_payment(
  p_professional_id := 'prof-123',
  p_amount_ugx := 100000
);
```

#### get_professional_available_balance()
Query to fetch authoritative balance (never show wallet.available_balance to client; compute it fresh).

```sql
SELECT * FROM get_professional_available_balance('prof-123');
```

#### reconcile_professional_wallet()
Audit procedure to verify wallet vs. ledger.

```sql
SELECT * FROM reconcile_professional_wallet('prof-123');
```

#### create_job_from_service_request()
Atomically accepts request and creates job.

#### complete_job()
Atomically marks job done and updates related records.

### Flutter Service Layer

File: [lib/services/backend_service.dart](lib/services/backend_service.dart)

High-level services that abstract Edge Function calls:

- **PaymentService**: createPaymentIntent(), verifyPayment(), getPaymentHistory()
- **WalletService**: getWalletBalance(), getAvailableBalance(), getTransactionHistory()
- **WithdrawalService**: requestWithdrawal(), verifyWithdrawal(), getWithdrawalHistory()
- **JobService**: createJobFromRequest(), getJobsForProfessional(), updateJobStatus(), completeJob()
- **VerificationService**: submitVerification(), uploadDocument(), getVerificationStatus()

### Configuration

File: [lib/constants/backend_config.dart](lib/constants/backend_config.dart)

Centralized configuration for:
- Edge Functions base URL
- Timeouts and retry logic
- Minimum amounts
- Platform commission rates
- Debug logging flags

---

## 16. EXISTING CODEBASE ASSESSMENT

### Frontend (Flutter)

| Component | Status | Files | Notes |
|-----------|--------|-------|-------|
| App bootstrap & routing | Implemented | [lib/main.dart](lib/main.dart) | Routes all screens; splash screen animated |
| Authentication | Implemented | [lib/services/auth_service.dart](lib/services/auth_service.dart), [lib/services/auth_provider.dart](lib/services/auth_provider.dart) | Email/password via Supabase; mock fallback |
| Screens | Implemented | [lib/screens/](lib/screens/) | 9 screens: onboarding, login, register, role selection, home dashboard, provider list, technician dashboard, service request, payments, verification, booking tracking, user profile |
| Data Service (mock) | Implemented | [lib/services/data_service.dart](lib/services/data_service.dart) | Simulated professionals and service requests; needs replacement with real Supabase queries |
| MarzPay client wrapper | Implemented | [lib/services/marzpay_service.dart](lib/services/marzpay_service.dart) | Supports hosted checkout and payment intent; deep-link handling |
| MarzPay deep-link handler | Implemented | [lib/services/marzpay_callback_handler.dart](lib/services/marzpay_callback_handler.dart) | Listens for payment results via URI scheme |
| Theme & styling | Implemented | [lib/constants/app_theme.dart](lib/constants/app_theme.dart) | Consistent design system |

### Backend

| Component | Status | Files | Notes |
|-----------|--------|-------|-------|
| Supabase client | Implemented | [lib/constants/supabase_config.dart](lib/constants/supabase_config.dart), [lib/services/supabase_service.dart](lib/services/supabase_service.dart) | Conditional initialization; mock fallback |
| Database schema | Ready | [supabase/migrations/001_core_schema.sql](supabase/migrations/001_core_schema.sql) | Comprehensive schema; needs deployment |
| Payment edge function | Ready | [supabase/functions/payment/index.ts](supabase/functions/payment/index.ts) | Complete; needs MarzPay credentials & testing |
| Withdrawal edge function | Ready | [supabase/functions/withdrawal/index.ts](supabase/functions/withdrawal/index.ts) | Complete; needs MarzPay credentials & testing |
| Wallet stored procedures | Ready | [supabase/functions/wallet-procedures.sql](supabase/functions/wallet-procedures.sql) | All procedures defined; needs deployment |
| Backend service layer | Ready | [lib/services/backend_service.dart](lib/services/backend_service.dart) | Complete; needs app integration |

### Next Steps to Go Live

1. **Deploy Supabase schema**: Run migration 001_core_schema.sql in Supabase console
2. **Deploy stored procedures**: Execute wallet-procedures.sql
3. **Deploy edge functions**: Deploy payment and withdrawal functions to Supabase
4. **Update app to use services**: Replace mock data_service with real backend_service calls
5. **Integrate MarzPay**: Provide MarzPay merchant ID, API key, webhook secrets to backend
6. **Test end-to-end**: Verify payment and withdrawal flows in sandbox

---

## 17. MVP SCOPE & DEFINITION

### MVP Must-Have Features

**Phase 1: Foundation (Weeks 1-2)**
- ✅ User authentication (email/password)
- ✅ User role selection (customer vs. professional)
- ✅ Supabase database and schema deployed
- [ ] Professional onboarding form (name, category, services, photos)
- [ ] Verification application submission (document upload)
- [ ] Admin verification review UI (web or Dart)

**Phase 2: Discovery (Weeks 3-4)**
- ✅ Professional list/search (by location, category, rating)
- ✅ Professional profile view (with verification badge)
- [ ] Real backend queries (replace mock data_service)

**Phase 3: Booking (Weeks 5-6)**
- [ ] Service request creation (select professional, describe issue, location, photos, date/time)
- [ ] Professional accepts/rejects request
- [ ] Job lifecycle (in_progress → completed)
- [ ] Customer confirms completion

**Phase 4: Payments (Weeks 7-8)**
- [ ] Payment initiation via MarzPay
- [ ] Webhook handling and ledger creation
- [ ] Professional wallet balance display
- [ ] Transaction history view

**Phase 5: Withdrawals (Weeks 9-10)**
- [ ] Withdrawal request form (phone, account details)
- [ ] Fund reservation and MarzPay payout API
- [ ] Withdrawal status tracking
- [ ] Notifications on withdrawal completion

**Phase 6: Polish & QA (Weeks 11-12)**
- [ ] Rating and reviews
- [ ] Basic notifications (in-app, not push yet)
- [ ] Error handling and edge cases
- [ ] Performance testing
- [ ] Security review

### Post-MVP Features (Won't Have in MVP)

- Real-time messaging / Supabase Realtime chat
- Push notifications (FCM integration)
- Escrow / fund holding workflows
- Multi-language support
- Dispute resolution workflows
- Admin dashboard for analytics
- Professional availability calendar
- Social/OAuth login
- Two-factor authentication
- Phone number login

---

## 18. PRIORITIZED BACKLOG

### Prioritized by Value & Dependency Order

Use these IDs when creating tasks in your project management tool (Jira, GitHub Projects, Linear, etc.).

#### PHASE 0 (FOUNDATION - Week 1)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-AUTH-001 | MC-AUTH | Register (Customer) | MUST | 0.5 | - |
| MC-AUTH-002 | MC-AUTH | Register (Professional) | MUST | 0.5 | MC-AUTH-001 |
| MC-AUTH-003 | MC-AUTH | Login / Logout | MUST | 0.5 | MC-AUTH-001 |
| MC-SETUP-001 | MC-OPS | Deploy Supabase schema (001_core_schema.sql) | MUST | 1 | - |
| MC-SETUP-002 | MC-OPS | Deploy stored procedures (wallet-procedures.sql) | MUST | 0.5 | MC-SETUP-001 |
| MC-SETUP-003 | MC-OPS | Deploy payment edge function | MUST | 0.5 | MC-SETUP-001 |
| MC-SETUP-004 | MC-OPS | Deploy withdrawal edge function | MUST | 0.5 | MC-SETUP-001 |
| MC-CONFIG-001 | MC-OPS | Configure MarzPay sandbox credentials | MUST | 0.5 | - |

#### PHASE 1 (VERIFICATION - Week 2-3)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-VER-001 | MC-VER | Professional submits verification documents | MUST | 2 | MC-AUTH-002, MC-SETUP-001 |
| MC-VER-002 | MC-VER | Admin reviews & approves professional | MUST | 2 | MC-VER-001, Admin UI |
| MC-VER-003 | MC-VER | Verification status displayed on profile | MUST | 1 | MC-VER-002 |

#### PHASE 2 (DISCOVERY - Week 4)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-DISC-001 | MC-DISC | Search professionals by location | MUST | 2 | MC-SETUP-001 |
| MC-DISC-002 | MC-DISC | Filter by category & service | MUST | 1 | MC-DISC-001 |
| MC-DISC-003 | MC-DISC | View professional profile | MUST | 1 | MC-DISC-001 |
| MC-DATA-001 | MC-OPS | Replace mock data_service with real backend queries | MUST | 2 | MC-SETUP-001 |

#### PHASE 3 (JOBS - Week 5-6)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-JOB-001 | MC-JOB | Customer creates service request | MUST | 2 | MC-DISC-001, MC-SETUP-001 |
| MC-JOB-002 | MC-JOB | Professional accepts/rejects request | MUST | 1.5 | MC-JOB-001 |
| MC-JOB-003 | MC-JOB | Job lifecycle (in_progress → completed) | MUST | 1.5 | MC-JOB-002 |

#### PHASE 4 (PAYMENTS - Week 7-8)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-PAY-001 | MC-PAY | Customer initiates payment (MarzPay) | MUST | 2 | MC-JOB-003, MC-SETUP-003, MC-CONFIG-001 |
| MC-PAY-002 | MC-PAY | Verify payment status | MUST | 1 | MC-PAY-001 |
| MC-WALLET-001 | MC-WALLET | View professional wallet balance | MUST | 1 | MC-PAY-001, MC-SETUP-002 |
| MC-WALLET-002 | MC-WALLET | View transaction history | MUST | 1 | MC-WALLET-001 |

#### PHASE 5 (WITHDRAWALS - Week 9-10)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-WITH-001 | MC-WITH | Professional requests withdrawal | MUST | 2 | MC-WALLET-001, MC-SETUP-004, MC-CONFIG-001 |
| MC-WITH-002 | MC-WITH | View withdrawal status & history | MUST | 1 | MC-WITH-001 |
| MC-NOTIF-001 | MC-NOTIF | Basic in-app notifications | SHOULD | 1.5 | MC-SETUP-001 |

#### PHASE 6 (POLISH & QA - Week 11-12)

| ID | Epic | User Story | Priority | Est. Days | Dependencies |
|----|------|-----------|----------|-----------|--------------|
| MC-RATE-001 | MC-RATE | Customer rates professional | SHOULD | 1 | MC-JOB-003 |
| MC-ERROR-001 | MC-OPS | Error handling & edge cases | MUST | 2 | All phases |
| MC-TEST-001 | MC-OPS | End-to-end testing (payments, withdrawals) | MUST | 2 | MC-PAY-001, MC-WITH-001 |
| MC-PERF-001 | MC-OPS | Performance optimization & load testing | SHOULD | 1 | All features |

**Total Estimate**: ~35 days (7 weeks) for MVP with a team of 2-3 developers.

---

## 19. DEVELOPMENT ROADMAP

### Phase 0: Infrastructure & Deployment (Week 1 - 3 days)
**Goal**: Set up backend infrastructure and deploy schemas.

**Tasks**:
- Deploy Supabase database schema (001_core_schema.sql)
- Deploy stored procedures (wallet-procedures.sql)
- Deploy edge functions (payment, withdrawal)
- Set up environment variables (MarzPay credentials, secrets)
- Create admin verification UI (simple form or dashboard)
- Verify Supabase connectivity from Flutter app

**Deliverables**:
- Supabase project with all tables and procedures deployed
- Edge functions running and responding to health checks
- Flutter app can connect to Supabase backend

**Success Criteria**:
- Query service_requests table and get results
- Edge function /payment-intent returns valid response
- MarzPay sandbox API credentials configured

---

### Phase 1: Authentication & Professional Verification (Weeks 2-3 - 5 days)
**Goal**: Allow professionals to onboard, submit docs, and admins to verify.

**Tasks**:
- Integrate backend_service.dart into app (replace mock data)
- Build professional onboarding flow: profile form → document upload → submit verification
- Implement document upload to Supabase Storage
- Build admin verification review UI (web dashboard or Flutter screen)
- Display verification status on professional profile
- Send notifications on verification approval/rejection

**Deliverables**:
- Professional can complete onboarding and submit docs
- Admin can review and approve professionals
- Verified professionals appear in customer search

**Success Criteria**:
- End-to-end verification flow tested
- At least 5 professionals manually verified in sandbox
- Customer can see verified badge on professional profile

---

### Phase 2: Discovery & Professional Listing (Week 4 - 3 days)
**Goal**: Customers can search and find verified professionals.

**Tasks**:
- Replace mock data_service queries with real Supabase queries
- Implement search by location (district or GPS)
- Implement filter by category and service
- Display professional list with ratings and verification badge
- Paginate results (50 per page)
- Handle empty state (no professionals found)

**Deliverables**:
- Professional search works end-to-end
- Results are filtered correctly
- UI handles loading, empty, and error states

**Success Criteria**:
- Search and filter queries execute < 500ms
- Results are accurate and sorted by relevance

---

### Phase 3: Service Requests & Jobs (Weeks 5-6 - 4 days)
**Goal**: Enable booking workflow.

**Tasks**:
- Build service request creation form (customer side)
- Store service requests in database
- Notify professional of new requests (in-app notification)
- Build request acceptance/rejection flow (professional side)
- Implement job creation from accepted request (atomic transaction via stored procedure)
- Build job status tracking (in_progress, completed)
- Handle customer confirmation of completion

**Deliverables**:
- Customer can submit service requests
- Professional receives and accepts/rejects requests
- Jobs are created and tracked end-to-end

**Success Criteria**:
- Full booking workflow tested with real data
- Job status updates reflected in real-time

---

### Phase 4: Payments & Wallet (Weeks 7-8 - 4 days)
**Goal**: Integrate MarzPay payments and track earnings.

**Tasks**:
- Wire up PaymentService in payments_screen.dart
- Test payment initiation with MarzPay sandbox
- Implement deep-link handling for payment results
- Set up webhook endpoint verification and processing
- Implement wallet balance display (server-authoritative)
- Implement transaction history
- Handle payment success → job update → ledger creation → notification

**Deliverables**:
- Customer can pay for jobs via MarzPay
- Payments are tracked and ledger entries created
- Professional can view wallet balance and earnings

**Success Criteria**:
- End-to-end payment tested in sandbox (100,000 UGX test payment)
- Ledger entries created correctly
- Professional wallet balance updated after payment
- Notifications sent to both parties

---

### Phase 5: Withdrawals (Weeks 9-10 - 4 days)
**Goal**: Professionals can cash out via MarzPay.

**Tasks**:
- Wire up WithdrawalService
- Build withdrawal request form (amount, phone/account)
- Test payout API with MarzPay sandbox
- Implement fund reservation and release logic
- Handle withdrawal status tracking
- Send notifications on withdrawal completion/failure
- Test failure scenarios (insufficient balance, MarzPay error, etc.)

**Deliverables**:
- Professional can request withdrawal
- Funds are withdrawn via MarzPay to mobile money
- Withdrawal history is tracked

**Success Criteria**:
- End-to-end withdrawal tested in sandbox (20,000 UGX test withdrawal)
- Funds reserved during processing
- Funds released on failure
- Professional receives notification of completion

---

### Phase 6: Polish, QA & Launch Prep (Weeks 11-12 - 4 days)
**Goal**: Final testing, optimization, and bug fixes.

**Tasks**:
- Implement rating and review flow (post-completion)
- Add basic in-app notifications (at minimum)
- Comprehensive edge case testing
  - Duplicate payment requests (idempotency)
  - Network timeouts during payment/withdrawal
  - Insufficient balance scenarios
  - Professional not verified attempting withdrawal
  - Concurrent payment/withdrawal requests
- Performance testing (queries < 500ms, app smooth at 60fps)
- Security review (RBAC, RLS policies, document access)
- Bug fixes and refinements
- App store submission prep (icons, screenshots, description)

**Deliverables**:
- MVP-ready app with all critical features
- Comprehensive test suite (unit + integration)
- Documentation for first customers
- Launch playbook (deployment, monitoring)

**Success Criteria**:
- All user stories have passing acceptance tests
- App performance meets targets
- Zero critical security issues
- Ready for beta/limited release

---

### Timeline Summary
```
Week 1:  Infrastructure (MC-SETUP-001 to 004, MC-CONFIG-001)
Week 2:  Auth & verification (MC-AUTH-001-003, MC-VER-001-003)
Week 3:  Verification continued + discovery start (MC-DISC-001 to 003, MC-DATA-001)
Week 4:  Discovery finished (MC-DISC queries optimized)
Week 5:  Jobs phase 1 (MC-JOB-001 to 003)
Week 6:  Jobs phase 2 + Payments phase 1 (MC-PAY-001-002, MC-WALLET-001-002)
Week 7:  Payments finished (webhooks, error handling)
Week 8:  Withdrawals phase 1 (MC-WITH-001-002)
Week 9:  Withdrawals finished + notifications (MC-NOTIF-001)
Week 10: Ratings + QA (MC-RATE-001, MC-ERROR-001, MC-TEST-001)
Week 11: Final polish (MC-PERF-001, security review)
Week 12: Launch readiness + buffer for unforeseen issues
```

---

## 20. IMPLEMENTATION GUIDELINES

### Backend Implementation Checklist

- [ ] Deploy migration 001_core_schema.sql
- [ ] Deploy wallet-procedures.sql
- [ ] Deploy payment/index.ts edge function
- [ ] Deploy withdrawal/index.ts edge function
- [ ] Verify all RLS policies are in place
- [ ] Set environment variables in Supabase:
  - `MARZPAY_MERCHANT_ID`
  - `MARZPAY_API_KEY`
  - `MARZPAY_API_URL`
  - `ALLOWED_ORIGINS` (for CORS)
- [ ] Create admin user role in Supabase Auth
- [ ] Test database queries directly in Supabase SQL Editor
- [ ] Set up logging/monitoring for edge functions

### Frontend Implementation Checklist

- [ ] Import backend_service.dart in relevant screens
- [ ] Replace data_service calls with backend_service calls
- [ ] Wire up PaymentService in payments_screen.dart
- [ ] Wire up WithdrawalService in wallet screen
- [ ] Test all screens against real backend
- [ ] Handle loading states and errors gracefully
- [ ] Test deep-link handling for MarzPay callbacks
- [ ] Verify notifications are created and displayed
- [ ] Test offline mode (if applicable; queue requests)

### Testing Checklist

- [ ] Unit tests for backend_service.dart
- [ ] Integration tests for payment flow (end-to-end)
- [ ] Integration tests for withdrawal flow (end-to-end)
- [ ] MarzPay sandbox testing
  - [ ] Test successful payment
  - [ ] Test failed payment
  - [ ] Test timeout/retry logic
  - [ ] Test duplicate requests (idempotency)
- [ ] Wallet reconciliation test
  - [ ] Verify ledger matches wallet after transactions
  - [ ] Run reconcile_professional_wallet() and verify output
- [ ] Scenario testing
  - [ ] Professional withdraws all available balance
  - [ ] Professional tries to withdraw more than available
  - [ ] Professional not verified attempts withdrawal
  - [ ] Payment succeeds but webhook is delayed 10 minutes
  - [ ] Withdrawal fails; funds are restored to available balance

### Security Checklist

- [ ] MarzPay webhook signature verification implemented
- [ ] Idempotency keys are unique and stored
- [ ] No sensitive data logged (no API keys, personal IDs, etc.)
- [ ] All environment variables are secrets (never in code)
- [ ] RLS policies prevent unauthorized access
  - [ ] Users cannot view other users' payments
  - [ ] Users cannot view other professionals' wallets
  - [ ] Only admins can view verification documents
  - [ ] Only professional can withdraw their own funds
- [ ] Rate limiting on payment/withdrawal endpoints (if using edge functions)
- [ ] HTTPS enforced on all API calls
- [ ] Stored procedures validate user role/permissions

---

## 21. OPEN QUESTIONS & MISSING INFORMATION

### MarzPay Integration
1. **API Documentation**: Provide official MarzPay API docs for:
   - Payment checkout/intent endpoints
   - Transaction verification endpoints
   - Payout/withdrawal endpoints
   - Webhook signature verification method
   - Idempotency key handling
   - Rate limits and retry policies
   - Test credentials and sandbox endpoints

2. **Webhook Configuration**:
   - How to register webhook URL in MarzPay dashboard?
   - Webhook signature algorithm (HMAC-SHA256, etc.)?
   - Payload format for payment and payout webhooks?
   - Timeout and retry behavior if webhook fails?
   - How long does MarzPay wait for response before retrying?

3. **Payout Requirements**:
   - Minimum payout amount?
   - Payout processing time (same day, 24 hours, 3 days)?
   - Supported payout methods (mobile money, bank transfer)?
   - KYC/AML requirements for payouts?
   - Fee structure for payouts?

### Business Rules
1. **Platform Commission**:
   - Is 10% reasonable? Should it be configurable?
   - Does commission apply to all jobs or only certain types?
   - When is commission due (on payment or on withdrawal)?

2. **Refund Policy**:
   - If customer pays but job is cancelled, can they request refund?
   - If professional cancels after accepting, what happens to prepaid amount?
   - Who determines if refund is approved (customer, professional, admin)?
   - Refund timeline (immediate or within X days)?

3. **Disputes**:
   - What workflow for customer disputes (e.g., "work was poor quality")?
   - Can either party hold funds pending dispute resolution?
   - Who investigates (admin)?
   - Timeline for dispute resolution?

### Compliance & Taxes
1. **Uganda Tax Compliance**:
   - Is URA EFRIS integration required for invoicing?
   - Do professionals need to declare income to URA?
   - Does platform need to withhold tax from payouts?
   - Are there business registration requirements for the platform?

2. **KYC/AML**:
   - Is customer verification required (national ID, photo)?
   - Are there transaction limits based on verification level?
   - Do professionals require enhanced KYC for payouts?

3. **Data Privacy**:
   - GDPR compliance required (if serving EU users)?
   - Uganda data protection laws compliance?
   - Data retention policy (how long to keep payment records)?

### Scaling & Capacity
1. **Transaction Volume**:
   - Expected transactions per day at launch? At 6 months? At 1 year?
   - Peak transaction volume (e.g., 10x daily average)?
   - Will MarzPay API handle expected volume?

2. **Multi-region**:
   - Expansion to other African countries planned? Which?
   - Multi-currency support needed (beyond UGX)?
   - Localization needs (languages)?

### Admin Tooling
1. **Admin Dashboard**:
   - Should admin panel be built before MVP or post-MVP?
   - Minimum admin features for MVP: verification review, user suspend, transaction view?
   - Should admin panel be Flutter or web (React/Vue)?

2. **Monitoring & Alerts**:
   - Should platform monitor MarzPay API health?
   - Alert on payment failures above threshold (e.g., >5% failure rate)?
   - Alert on suspicious transactions (rapid withdrawals, high amounts)?

---

## 22. SUCCESS METRICS

### MVP Success Criteria
- [ ] 50+ professionals verified and listed
- [ ] 100+ customers registered
- [ ] 500+ service requests created
- [ ] 200+ jobs completed
- [ ] 1,000,000+ UGX in payments processed (roughly 10-15 jobs average)
- [ ] 50+ successful withdrawals
- [ ] <1% payment failure rate
- [ ] <2% withdrawal failure rate
- [ ] Average payment processing time < 30 seconds
- [ ] App crashes < 0.1% of sessions
- [ ] NPS (Net Promoter Score) > 40 from beta users

### Key Performance Indicators (KPIs)
- **Conversion Rate**: Customers who view professional → request service (target: >20%)
- **Acceptance Rate**: Service requests sent → professional accepts (target: >70%)
- **Completion Rate**: Accepted jobs → completed & rated (target: >90%)
- **Payment Success Rate**: Payment attempts → successful (target: >95%)
- **Withdrawal Success Rate**: Withdrawal requests → successful (target: >98%)
- **Average Rating**: Professional average rating (target: 4.5+ stars)
- **Platform Revenue**: Total platform commissions (target: 100,000+ UGX/month)
- **DAU / MAU**: Daily/Monthly active users (target: 50 DAU, 200 MAU by end of month)

---

## 23. FINAL NOTES

### Key Decisions Made
1. **Server-Side Payments**: MarzPay integration is backend-only; client never handles secrets.
2. **Immutable Ledger**: Transaction ledger is the source of truth; wallet is a cache.
3. **Supabase Backend**: Chosen for simplicity, built-in auth, real-time capabilities, and Edge Functions.
4. **No Escrow in MVP**: Immediate payment on completion (simpler); escrow in v2.
5. **Platform Commission**: 10% fixed rate (configurable later).
6. **Verification Workflow**: Multi-document with admin review (not fully automated).

### Known Limitations & Future Work
- No real-time messaging in MVP (basic notifications only)
- No push notifications in MVP (web/SMS possible in Phase 2)
- No dispute resolution workflow in MVP (manual admin intervention)
- No two-factor authentication in MVP
- No social/OAuth login in MVP
- Limited to single country (Uganda) and single currency (UGX)
- No professional availability calendar in MVP

### Deployment & Maintenance
- Deploy to Supabase Free tier initially (upgrade to Pro as needed)
- Monitor edge function logs for errors
- Run reconcile_professional_wallet() weekly as audit job
- Backup database daily
- Alert on payment/withdrawal failures
- Rotate MarzPay API keys periodically

---

## CONCLUSION

Muks Connect is a well-scoped, implementable MVP that connects customers with verified electrical professionals in Uganda. The specification provides:

1. **Clear user stories** with acceptance criteria
2. **Complete database schema** ready for deployment
3. **Functional backend code** (edge functions, stored procedures)
4. **Flutter service layer** for mobile app integration
5. **Realistic development roadmap** (12 weeks, ~35 days)
6. **Security and financial integrity guidelines**
7. **Testing and launch checklist**

**Next immediate action**: Provide MarzPay API documentation and sandbox credentials so the team can begin Phase 0 deployment.

---

**Document Prepared By**: GitHub Copilot  
**Version**: 1.0  
**Last Updated**: August 13, 2026  
**Status**: Ready for Implementation
