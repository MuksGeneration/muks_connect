import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

function requiredEnv(...names: string[]): string {
  const value = names.map((name) => Deno.env.get(name)).find(Boolean);
  if (!value) {
    throw new Error(`Missing required Edge Function secret: ${names.join(" or ")}`);
  }
  return value;
}

const supabaseUrl = requiredEnv("SUPABASE_URL");
const supabaseServiceKey = requiredEnv("SUPABASE_SECRET_KEY", "SUPABASE_SERVICE_ROLE_KEY");

const supabase = createClient(supabaseUrl, supabaseServiceKey);

async function getSecret(key: string): Promise<string> {
  const envValue = Deno.env.get(key);
  if (envValue) return envValue;

  const { data, error } = await supabase
    .from("secrets")
    .select("value")
    .eq("key", key)
    .maybeSingle();

  if (error || !data) {
    throw new Error(`Missing required secret: ${key}`);
  }
  return data.value;
}

const marzpayMerchantId = await getSecret("MARZPAY_MERCHANT_ID");
const marzpayApiKey = await getSecret("MARZPAY_API_KEY");
const marzpayApiSecret = await getSecret("MARZPAY_API_SECRET");
const marzpayApiUrl = Deno.env.get("MARZPAY_API_URL") || "https://api.marzpay.co.ug";

// MarzPay authenticates API calls with HTTP Basic auth (key:secret).
// MARZPAY_BASIC_AUTH can override with a pre-computed base64 value.
const marzpayBasicAuthHeader = Deno.env.get("MARZPAY_BASIC_AUTH")
  ? `Basic ${Deno.env.get("MARZPAY_BASIC_AUTH")}`
  : `Basic ${btoa(`${marzpayApiKey}:${marzpayApiSecret}`)}`;

// Platform commission rate for professional earnings. Must match
// BackendConfig.platformCommissionRate on the Flutter side (default 10%).
const platformCommissionRate = Number((await getSecret("PLATFORM_COMMISSION_RATE")) || "0.10");
if (!(platformCommissionRate > 0 && platformCommissionRate < 1)) {
  throw new Error("PLATFORM_COMMISSION_RATE must be a number between 0 and 1");
}

// Optional but strongly recommended: when set, webhook requests without a
// valid X-MarzPay-Signature are rejected. Enable signing in MarzPay's
// Business Settings and set this secret on the Edge Function.
const webhookSecretQuery = await supabase
  .from("secrets")
  .select("value")
  .eq("key", "MARZPAY_WEBHOOK_SECRET")
  .maybeSingle();
const marzpayWebhookSecret = Deno.env.get("MARZPAY_WEBHOOK_SECRET") || webhookSecretQuery?.data?.value;

// ============================================================================
// WEBHOOK SIGNATURE VERIFICATION (shared pattern)
//
// Verifies an HMAC-SHA256 signature of the RAW request body against the
// X-MarzPay-Signature header using MARZPAY_WEBHOOK_SECRET. Accepts the
// digest in hex or base64 form. Comparison is constant-time.
//
// If MARZPAY_WEBHOOK_SECRET is NOT configured the check is skipped with a
// loud warning (MarzPay signing is opt-in per business account); set the
// secret in production.
// ============================================================================

function timingSafeEqual(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
  return diff === 0;
}

async function verifyWebhookSignature(req: Request, rawBody: string): Promise<boolean> {
  if (!marzpayWebhookSecret) {
    console.warn(
      "MARZPAY_WEBHOOK_SECRET is not configured — webhook signature verification SKIPPED. " +
        "Enable signing in MarzPay Business Settings and set MARZPAY_WEBHOOK_SECRET."
    );
    return true;
  }

  const signatureHeader = req.headers.get("x-marzpay-signature")?.trim();
  if (!signatureHeader) return false;

  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(marzpayWebhookSecret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const mac = await crypto.subtle.sign("HMAC", key, encoder.encode(rawBody));
  const bytes = new Uint8Array(mac);

  const expectedHex = Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  const expectedBase64 = btoa(String.fromCharCode(...bytes));

  const received = encoder.encode(signatureHeader.toLowerCase());
  return (
    timingSafeEqual(encoder.encode(expectedHex), received) ||
    timingSafeEqual(encoder.encode(expectedBase64), received)
  );
}

// ============================================================================
// PAYMENT INTENT: Customer initiates payment for a job
// POST /payment-intent
// ============================================================================

async function createPaymentIntent(req: Request): Promise<Response> {
  const origin = req.headers.get("origin");
  const allowedOrigins = Deno.env.get("ALLOWED_ORIGINS");
  if (allowedOrigins && origin !== allowedOrigins) {
    return new Response(JSON.stringify({ error: "Unauthorized origin" }), { status: 403 });
  }

  const { job_id, customer_id } = await req.json();

  // 1. Validate request
  if (!job_id || !customer_id) {
    return new Response(JSON.stringify({ error: "Missing job_id or customer_id" }), { status: 400 });
  }

  // 2. Fetch job details
  const { data: job, error: jobError } = await supabase
    .from("jobs")
    .select("*, service_requests(service_id, description, location)")
    .eq("id", job_id)
    .eq("customer_id", customer_id)
    .single();

  if (jobError || !job) {
    return new Response(JSON.stringify({ error: "Job not found or unauthorized" }), { status: 404 });
  }

  // 3. Check if job is already paid
  if (job.payment_status === "paid") {
    return new Response(JSON.stringify({ error: "Job already paid" }), { status: 400 });
  }

  // 4. Check if payment already exists (avoid duplicates)
  const { data: existingPayment } = await supabase
    .from("payments")
    .select("id")
    .eq("job_id", job_id)
    .eq("status", "pending")
    .maybeSingle();

  let payment_id = existingPayment?.id;

  if (!payment_id) {
    // 5. Create Payment record with idempotency key
    const idempotencyKey = `payment-${job_id}-${Date.now()}`;
    const { data: payment, error: paymentError } = await supabase
      .from("payments")
      .insert({
        job_id,
        customer_id,
        amount_ugx: job.amount_ugx,
        currency: "UGX",
        status: "pending",
        payment_method: "marzpay",
        idempotency_key: idempotencyKey,
        initiated_at: new Date().toISOString(),
      })
      .select()
      .single();

    if (paymentError) {
      console.error("Error creating payment record:", paymentError);
      return new Response(JSON.stringify({ error: "Failed to create payment record" }), { status: 500 });
    }
    payment_id = payment.id;
  }

  // 6. Call MarzPay API to create payment intent
  const marzpayPayload = {
    merchant_id: marzpayMerchantId,
    amount: job.amount_ugx * 100, // MarzPay expects amount in cents
    currency: "UGX",
    order_id: job_id, // Use job_id as order reference
    payment_id: payment_id, // Internal payment tracking ID
    customer_email: "", // Fetch from customer profile if needed
    customer_phone: "", // Fetch from customer profile if needed
    description: `Payment for electrical service: ${job.service_requests?.description || "Service"}`,
    return_url: `muksconnect://payment-result?payment_id=${payment_id}`,
    callback_url: `${supabaseUrl}/functions/v1/payment/payment-webhook`, // Webhook for async status updates
    metadata: {
      job_id,
      customer_id,
      payment_id,
      professional_id: job.professional_id,
    },
  };

  try {
    const marzpayResponse = await fetch(`${marzpayApiUrl}/v1/checkout/create`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: marzpayBasicAuthHeader,
      },
      body: JSON.stringify(marzpayPayload),
    });

    if (!marzpayResponse.ok) {
      const errorBody = await marzpayResponse.text();
      console.error("MarzPay error:", errorBody);
      return new Response(JSON.stringify({ error: "Failed to create MarzPay checkout" }), { status: 500 });
    }

    const marzpayData = await marzpayResponse.json();

    // 7. Update Payment record with provider reference (if MarzPay returned one)
    if (marzpayData.checkout_url || marzpayData.transaction_id) {
      await supabase
        .from("payments")
        .update({
          status: "processing",
          provider_transaction_id: marzpayData.transaction_id,
          provider_response: marzpayData,
          updated_at: new Date().toISOString(),
        })
        .eq("id", payment_id);
    }

    return new Response(
      JSON.stringify({
        payment_id,
        checkout_url: marzpayData.checkout_url,
        transaction_id: marzpayData.transaction_id,
        amount_ugx: job.amount_ugx,
      }),
      { status: 200 }
    );
  } catch (error) {
    console.error("Error calling MarzPay:", error);
    return new Response(JSON.stringify({ error: "MarzPay service unavailable" }), { status: 503 });
  }
}

// ============================================================================
// VERIFY PAYMENT STATUS: Check if payment succeeded
// GET /verify-payment?payment_id=...
// ============================================================================

async function verifyPayment(req: Request): Promise<Response> {
  const url = new URL(req.url);
  const payment_id = url.searchParams.get("payment_id");
  const customer_id = url.searchParams.get("customer_id");

  if (!payment_id || !customer_id) {
    return new Response(JSON.stringify({ error: "Missing payment_id or customer_id" }), { status: 400 });
  }

  // Fetch payment record
  const { data: payment, error: paymentError } = await supabase
    .from("payments")
    .select("*")
    .eq("id", payment_id)
    .eq("customer_id", customer_id)
    .single();

  if (paymentError || !payment) {
    return new Response(JSON.stringify({ error: "Payment not found" }), { status: 404 });
  }

  // If payment status is already final, return it
  if (["successful", "failed", "cancelled"].includes(payment.status)) {
    return new Response(JSON.stringify({ status: payment.status, payment }), { status: 200 });
  }

  // If provider transaction exists, query MarzPay for status
  if (payment.provider_transaction_id) {
    try {
      const marzpayResponse = await fetch(`${marzpayApiUrl}/v1/transactions/${payment.provider_transaction_id}`, {
        method: "GET",
        headers: {
          Authorization: marzpayBasicAuthHeader,
        },
      });

      if (marzpayResponse.ok) {
        const marzpayData = await marzpayResponse.json();

        // Map MarzPay status to our status
        let paymentStatus = "processing";
        if (marzpayData.status === "completed" || marzpayData.status === "successful") {
          paymentStatus = "successful";
        } else if (marzpayData.status === "failed") {
          paymentStatus = "failed";
        }

        // Update our payment record if status changed
        if (paymentStatus !== payment.status) {
          await supabase
            .from("payments")
            .update({
              status: paymentStatus,
              provider_response: marzpayData,
              completed_at: paymentStatus === "successful" ? new Date().toISOString() : null,
              updated_at: new Date().toISOString(),
            })
            .eq("id", payment_id);

          // If successful, update job and create ledger entry
          if (paymentStatus === "successful") {
            await handleSuccessfulPayment(payment_id, payment.job_id, customer_id);
          }
        }

        return new Response(JSON.stringify({ status: paymentStatus, payment }), { status: 200 });
      }
    } catch (error) {
      console.error("Error checking MarzPay status:", error);
    }
  }

  return new Response(JSON.stringify({ status: payment.status, payment }), { status: 200 });
}

// ============================================================================
// HANDLE SUCCESSFUL PAYMENT (internal)
// ============================================================================

async function handleSuccessfulPayment(payment_id: string, job_id: string, customer_id: string): Promise<void> {
  // 1. Update job payment status
  const { data: job, error: jobError } = await supabase
    .from("jobs")
    .update({
      payment_status: "paid",
      payment_id: payment_id,
      updated_at: new Date().toISOString(),
    })
    .eq("id", job_id)
    .select()
    .single();

  if (jobError) {
    console.error("Error updating job:", jobError);
    return;
  }

  // 2. Get payment details
  const { data: payment } = await supabase
    .from("payments")
    .select("*")
    .eq("id", payment_id)
    .single();

  // 3. Create ledger entries
  // Entry 1: Customer payment debit
  await supabase.from("transaction_ledger").insert({
    transaction_type: "customer_payment",
    user_id: customer_id,
    job_id: job_id,
    payment_id: payment_id,
    amount_ugx: -payment.amount_ugx,
    status: "completed",
    provider: "marzpay",
    provider_reference: payment.provider_transaction_id,
    notes: `Customer payment for job ${job_id}`,
  });

  // Entry 2: Professional earning credit (platform commission deducted)
  const commission_ugx = payment.amount_ugx * platformCommissionRate;
  const professional_earning_ugx = payment.amount_ugx - commission_ugx;

  const { data: prof } = await supabase
    .from("jobs")
    .select("professional_id")
    .eq("id", job_id)
    .single();

  await supabase.from("transaction_ledger").insert({
    transaction_type: "professional_earning",
    professional_id: prof.professional_id,
    user_id: (
      await supabase.from("professional_profiles").select("user_id").eq("id", prof.professional_id).single()
    ).data.user_id,
    job_id: job_id,
    payment_id: payment_id,
    amount_ugx: professional_earning_ugx,
    status: "completed",
    provider: "marzpay",
    provider_reference: payment.provider_transaction_id,
    notes: `Earning for completed job ${job_id}`,
  });

  // Entry 3: Platform commission
  await supabase.from("transaction_ledger").insert({
    transaction_type: "platform_commission",
    user_id: null,
    job_id: job_id,
    payment_id: payment_id,
    amount_ugx: commission_ugx,
    status: "completed",
    provider: "marzpay",
    provider_reference: payment.provider_transaction_id,
    notes: `Platform commission (${(platformCommissionRate * 100).toFixed(1)}%) for job ${job_id}`,
  });

  // 4. Update professional wallet
  await supabase.rpc("update_professional_balance_on_payment", {
    p_professional_id: prof.professional_id,
    p_amount_ugx: professional_earning_ugx,
  });

  // 5. Create notification for professional
  await supabase.from("notifications").insert({
    user_id: (
      await supabase.from("professional_profiles").select("user_id").eq("id", prof.professional_id).single()
    ).data.user_id,
    notification_type: "payment_successful",
    title: "Payment Received",
    message: `You've earned UGX ${professional_earning_ugx.toFixed(0)} for job ${job_id}`,
    related_id: payment_id,
  });

  // 6. Create notification for customer
  await supabase.from("notifications").insert({
    user_id: customer_id,
    notification_type: "payment_successful",
    title: "Payment Confirmed",
    message: `Your payment of UGX ${payment.amount_ugx.toFixed(0)} has been confirmed`,
    related_id: payment_id,
  });
}

// ============================================================================
// PAYMENT WEBHOOK: MarzPay calls this to notify status changes
// POST /payment-webhook
// ============================================================================

async function paymentWebhook(req: Request): Promise<Response> {
  const rawBody = await req.text();

  if (!(await verifyWebhookSignature(req, rawBody))) {
    return new Response(JSON.stringify({ error: "Invalid signature" }), { status: 401 });
  }

  const payload = JSON.parse(rawBody);
  const { payment_id, status, transaction_id, metadata } = payload;

  if (!payment_id || !status) {
    return new Response(JSON.stringify({ error: "Missing payment_id or status" }), { status: 400 });
  }

  const { data: payment, error: fetchError } = await supabase
    .from("payments")
    .select("*")
    .eq("id", payment_id)
    .single();

  if (fetchError || !payment) {
    return new Response(JSON.stringify({ error: "Payment not found" }), { status: 404 });
  }

  // Check for duplicate webhook (idempotency via payment_id + status)
  if (payment.status === status && payment.provider_transaction_id === transaction_id) {
    return new Response(JSON.stringify({ acknowledged: true }), { status: 200 });
  }

  // Map MarzPay status to our status
  let newStatus = status === "completed" ? "successful" : status === "failed" ? "failed" : payment.status;

  // Update payment record
  await supabase
    .from("payments")
    .update({
      status: newStatus,
      provider_transaction_id: transaction_id || payment.provider_transaction_id,
      provider_response: payload,
      completed_at: newStatus === "successful" ? new Date().toISOString() : null,
      updated_at: new Date().toISOString(),
    })
    .eq("id", payment_id);

  // Handle successful payment
  if (newStatus === "successful" && payment.status !== "successful") {
    await handleSuccessfulPayment(payment_id, payment.job_id, payment.customer_id);
  }

  return new Response(JSON.stringify({ acknowledged: true }), { status: 200 });
}

// ============================================================================
// ROUTER
// ============================================================================

serve(async (req: Request) => {
  const url = new URL(req.url);
  // Normalise path: strip the /payment prefix Supabase Gateway injects, e.g.
  //   /payment/payment-intent -> /payment-intent
  //   /payment-intent         -> /payment-intent  (direct invocation)
  const pathname = url.pathname.replace(/^\/payment/, "") || "/";

  // CORS
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 200,
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE",
        "Access-Control-Allow-Headers": "Content-Type, Authorization",
      },
    });
  }

  try {
    if (pathname === "/payment-intent" && req.method === "POST") {
      return await createPaymentIntent(req);
    } else if (pathname === "/verify-payment" && req.method === "GET") {
      return await verifyPayment(req);
    } else if (pathname === "/payment-webhook" && req.method === "POST") {
      return await paymentWebhook(req);
    } else {
      return new Response(JSON.stringify({ error: "Not found", path: pathname }), { status: 404 });
    }
  } catch (error) {
    console.error("Unhandled error:", error);
    return new Response(JSON.stringify({ error: "Internal server error" }), { status: 500 });
  }
});
