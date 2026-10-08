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
// WEBHOOK SIGNATURE VERIFICATION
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
// REQUEST WITHDRAWAL: Professional requests payout
// POST /request-withdrawal
// ============================================================================

async function requestWithdrawal(req: Request): Promise<Response> {
  const origin = req.headers.get("origin");
  const allowedOrigins = Deno.env.get("ALLOWED_ORIGINS");
  if (allowedOrigins && origin !== allowedOrigins) {
    return new Response(JSON.stringify({ error: "Unauthorized origin" }), { status: 403 });
  }

  const { amount_requested_ugx, payout_details } = await req.json();
  const authHeader = req.headers.get("authorization");
  const token = authHeader?.replace("Bearer ", "");

  if (!token) {
    return new Response(JSON.stringify({ error: "Missing authentication" }), { status: 401 });
  }

  // Verify user authentication and get user ID
  const { data: { user }, error: authError } = await supabase.auth.getUser(token);

  if (authError || !user) {
    return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401 });
  }

  // 1. Get professional profile
  const { data: professionalProfile, error: profError } = await supabase
    .from("professional_profiles")
    .select("id, is_verified, verification_status")
    .eq("user_id", user.id)
    .single();

  if (profError || !professionalProfile) {
    return new Response(JSON.stringify({ error: "Professional profile not found" }), { status: 404 });
  }

  // 2. Validate withdrawal amount
  if (!amount_requested_ugx || amount_requested_ugx <= 0) {
    return new Response(JSON.stringify({ error: "Invalid withdrawal amount" }), { status: 400 });
  }

  // 3. Validate payout details
  if (!payout_details || !payout_details.phone_number || !payout_details.account_name) {
    return new Response(JSON.stringify({ error: "Missing or invalid payout details" }), { status: 400 });
  }

  // 4. Server-side eligibility check via stored procedure — single source of
  // truth for verification status + sufficient-balance rules.
  const { data: eligibilityRows, error: eligibilityError } = await supabase.rpc(
    "verify_withdrawal_eligibility",
    {
      p_professional_id: professionalProfile.id,
      p_requested_amount_ugx: amount_requested_ugx,
    }
  );

  if (eligibilityError) {
    console.error("Eligibility check failed:", eligibilityError);
    return new Response(JSON.stringify({ error: "Failed to verify withdrawal eligibility" }), { status: 500 });
  }

  const eligibility = Array.isArray(eligibilityRows) ? eligibilityRows[0] : eligibilityRows;

  if (!eligibility?.is_eligible) {
    return new Response(
      JSON.stringify({
        error: eligibility?.reason || "Not eligible for withdrawal",
      }),
      { status: 403 }
    );
  }

  const availableBalanceUgx = Number(eligibility.available_balance);
  const pendingBalanceUgx = Number(eligibility.pending_balance);

  // 5. Create Withdrawal record with idempotency key
  const idempotencyKey = `withdrawal-${professionalProfile.id}-${Date.now()}`;
  const { data: withdrawal, error: withdrawalError } = await supabase
    .from("withdrawals")
    .insert({
      professional_id: professionalProfile.id,
      amount_requested_ugx,
      status: "pending",
      withdrawal_method: "marzpay",
      payout_details,
      idempotency_key: idempotencyKey,
      requested_at: new Date().toISOString(),
    })
    .select()
    .single();

  if (withdrawalError) {
    console.error("Error creating withdrawal record:", withdrawalError);
    return new Response(JSON.stringify({ error: "Failed to create withdrawal record" }), { status: 500 });
  }

  // 6. Reserve funds (move from available to pending-reserve in wallet)
  const { error: reserveError } = await supabase
    .from("professional_wallet")
    .update({
      available_balance_ugx: availableBalanceUgx - amount_requested_ugx,
      pending_balance_ugx: pendingBalanceUgx + amount_requested_ugx,
      updated_at: new Date().toISOString(),
    })
    .eq("professional_id", professionalProfile.id);

  if (reserveError) {
    console.error("Error reserving funds:", reserveError);
    // Attempt to delete withdrawal record if fund reservation fails
    await supabase.from("withdrawals").delete().eq("id", withdrawal.id);
    return new Response(JSON.stringify({ error: "Failed to reserve funds" }), { status: 500 });
  }

  // 9. Call MarzPay API to process payout
  const marzpayPayload = {
    merchant_id: marzpayMerchantId,
    amount: amount_requested_ugx * 100, // MarzPay expects amount in cents
    currency: "UGX",
    withdrawal_id: withdrawal.id,
    professional_id: professionalProfile.id,
    payout_method: "mobile_money",
    phone_number: payout_details.phone_number,
    account_name: payout_details.account_name,
    account_number: payout_details.account_number || null,
    bank_code: payout_details.bank_code || null,
    description: `Withdrawal request from professional`,
    metadata: {
      withdrawal_id: withdrawal.id,
      professional_id: professionalProfile.id,
    },
  };

  try {
    const marzpayResponse = await fetch(`${marzpayApiUrl}/v1/payouts/create`, {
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

      // Reverse fund reservation on MarzPay error
      await supabase
        .from("professional_wallet")
        .update({
          available_balance_ugx: availableBalanceUgx,
          pending_balance_ugx: pendingBalanceUgx,
          updated_at: new Date().toISOString(),
        })
        .eq("professional_id", professionalProfile.id);

      // Update withdrawal status to failed
      await supabase
        .from("withdrawals")
        .update({
          status: "failed",
          failed_reason: "MarzPay API error",
          updated_at: new Date().toISOString(),
        })
        .eq("id", withdrawal.id);

      return new Response(JSON.stringify({ error: "Failed to process withdrawal via MarzPay" }), { status: 500 });
    }

    const marzpayData = await marzpayResponse.json();

    // 10. Update Withdrawal record with MarzPay reference
    await supabase
      .from("withdrawals")
      .update({
        status: "processing",
        provider_transaction_id: marzpayData.payout_id || marzpayData.transaction_id,
        provider_response: marzpayData,
        updated_at: new Date().toISOString(),
      })
      .eq("id", withdrawal.id);

    // 11. Create transaction ledger entry
    await supabase.from("transaction_ledger").insert({
      transaction_type: "withdrawal",
      user_id: user.id,
      professional_id: professionalProfile.id,
      withdrawal_id: withdrawal.id,
      amount_ugx: -amount_requested_ugx,
      status: "pending",
      provider: "marzpay",
      provider_reference: marzpayData.payout_id || marzpayData.transaction_id,
      notes: `Withdrawal request for ${amount_requested_ugx} UGX`,
    });

    // 12. Create notification
    await supabase.from("notifications").insert({
      user_id: user.id,
      notification_type: "withdrawal_requested",
      title: "Withdrawal Request Submitted",
      message: `Your withdrawal request for UGX ${amount_requested_ugx.toFixed(0)} has been submitted and is being processed.`,
      related_id: withdrawal.id,
    });

    return new Response(
      JSON.stringify({
        withdrawal_id: withdrawal.id,
        status: "processing",
        amount_requested_ugx,
        transaction_id: marzpayData.payout_id || marzpayData.transaction_id,
      }),
      { status: 200 }
    );
  } catch (error) {
    console.error("Error calling MarzPay payout API:", error);

    // Reverse fund reservation on network error
    await supabase
      .from("professional_wallet")
      .update({
        available_balance_ugx: availableBalanceUgx,
        pending_balance_ugx: pendingBalanceUgx,
        updated_at: new Date().toISOString(),
      })
      .eq("professional_id", professionalProfile.id);

    // Update withdrawal status to failed
    await supabase
      .from("withdrawals")
      .update({
        status: "failed",
        failed_reason: "MarzPay service unavailable",
        updated_at: new Date().toISOString(),
      })
      .eq("id", withdrawal.id);

    return new Response(JSON.stringify({ error: "MarzPay service unavailable" }), { status: 503 });
  }
}

// ============================================================================
// VERIFY WITHDRAWAL STATUS: Check withdrawal progress
// GET /verify-withdrawal?withdrawal_id=...
// ============================================================================

async function verifyWithdrawal(req: Request): Promise<Response> {
  const url = new URL(req.url);
  const withdrawal_id = url.searchParams.get("withdrawal_id");
  const authHeader = req.headers.get("authorization");
  const token = authHeader?.replace("Bearer ", "");

  if (!token) {
    return new Response(JSON.stringify({ error: "Missing authentication" }), { status: 401 });
  }

  if (!withdrawal_id) {
    return new Response(JSON.stringify({ error: "Missing withdrawal_id" }), { status: 400 });
  }

  // Verify user and get professional profile
  const { data: { user }, error: authError } = await supabase.auth.getUser(token);
  if (authError || !user) {
    return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401 });
  }

  const { data: professionalProfile } = await supabase
    .from("professional_profiles")
    .select("id")
    .eq("user_id", user.id)
    .single();

  // Fetch withdrawal record (ensure it belongs to the authenticated user)
  const { data: withdrawal, error: withdrawalError } = await supabase
    .from("withdrawals")
    .select("*")
    .eq("id", withdrawal_id)
    .eq("professional_id", professionalProfile.id)
    .single();

  if (withdrawalError || !withdrawal) {
    return new Response(JSON.stringify({ error: "Withdrawal not found or unauthorized" }), { status: 404 });
  }

  // If withdrawal status is already final, return it
  if (["completed", "failed", "cancelled", "reversed"].includes(withdrawal.status)) {
    return new Response(JSON.stringify({ status: withdrawal.status, withdrawal }), { status: 200 });
  }

  // Query MarzPay for status update
  if (withdrawal.provider_transaction_id) {
    try {
      const marzpayResponse = await fetch(`${marzpayApiUrl}/v1/payouts/${withdrawal.provider_transaction_id}`, {
        method: "GET",
        headers: {
          Authorization: marzpayBasicAuthHeader,
        },
      });

      if (marzpayResponse.ok) {
        const marzpayData = await marzpayResponse.json();

        // Map MarzPay status to our status
        let newStatus = withdrawal.status;
        if (marzpayData.status === "completed" || marzpayData.status === "successful") {
          newStatus = "completed";
        } else if (marzpayData.status === "failed") {
          newStatus = "failed";
        }

        // Update withdrawal record if status changed
        if (newStatus !== withdrawal.status) {
          await supabase
            .from("withdrawals")
            .update({
              status: newStatus,
              provider_response: marzpayData,
              processed_at: newStatus === "completed" ? new Date().toISOString() : null,
              updated_at: new Date().toISOString(),
            })
            .eq("id", withdrawal_id);

          // If withdrawal failed, reverse the fund reservation
          if (newStatus === "failed" && withdrawal.status === "processing") {
            await reverseFundReservation(withdrawal_id, withdrawal.professional_id, withdrawal.amount_requested_ugx);
          }

          // If successful, create final ledger entry
          if (newStatus === "completed") {
            await completeWithdrawal(withdrawal_id, withdrawal.professional_id, user.id, withdrawal.amount_requested_ugx);
          }
        }

        return new Response(JSON.stringify({ status: newStatus, withdrawal }), { status: 200 });
      }
    } catch (error) {
      console.error("Error checking MarzPay payout status:", error);
    }
  }

  return new Response(JSON.stringify({ status: withdrawal.status, withdrawal }), { status: 200 });
}

// ============================================================================
// REVERSE FUND RESERVATION (internal)
// ============================================================================

async function reverseFundReservation(withdrawal_id: string, professional_id: string, amount_ugx: number): Promise<void> {
  const { data: wallet } = await supabase
    .from("professional_wallet")
    .select("available_balance_ugx, pending_balance_ugx")
    .eq("professional_id", professional_id)
    .single();

  // Move funds back from pending to available
  await supabase
    .from("professional_wallet")
    .update({
      available_balance_ugx: wallet.available_balance_ugx + amount_ugx,
      pending_balance_ugx: Math.max(0, wallet.pending_balance_ugx - amount_ugx),
      updated_at: new Date().toISOString(),
    })
    .eq("professional_id", professional_id);

  // Create reversal ledger entry
  await supabase.from("transaction_ledger").insert({
    transaction_type: "reversal",
    professional_id: professional_id,
    withdrawal_id: withdrawal_id,
    amount_ugx: amount_ugx, // Positive because it's a reversal
    status: "completed",
    notes: `Failed withdrawal reversal - funds returned to available balance`,
  });
}

// ============================================================================
// COMPLETE WITHDRAWAL (internal)
// ============================================================================

async function completeWithdrawal(withdrawal_id: string, professional_id: string, user_id: string, amount_ugx: number): Promise<void> {
  // The pending balance should already be reserved; now we finalize it as "withdrawn"
  const { data: wallet } = await supabase
    .from("professional_wallet")
    .select("withdrawn_amount_ugx")
    .eq("professional_id", professional_id)
    .single();

  await supabase
    .from("professional_wallet")
    .update({
      pending_balance_ugx: 0,
      withdrawn_amount_ugx: wallet.withdrawn_amount_ugx + amount_ugx,
      updated_at: new Date().toISOString(),
    })
    .eq("professional_id", professional_id);

  // Update ledger with "completed" status
  await supabase
    .from("transaction_ledger")
    .update({
      status: "completed",
      updated_at: new Date().toISOString(),
    })
    .eq("withdrawal_id", withdrawal_id);

  // Create notification
  await supabase.from("notifications").insert({
    user_id: user_id,
    notification_type: "withdrawal_successful",
    title: "Withdrawal Completed",
    message: `Your withdrawal of UGX ${amount_ugx.toFixed(0)} has been successfully processed.`,
    related_id: withdrawal_id,
  });
}

// ============================================================================
// WITHDRAWAL WEBHOOK: MarzPay calls this to notify status changes
// POST /withdrawal-webhook
// ============================================================================

async function withdrawalWebhook(req: Request): Promise<Response> {
  const rawBody = await req.text();

  if (!(await verifyWebhookSignature(req, rawBody))) {
    return new Response(JSON.stringify({ error: "Invalid signature" }), { status: 401 });
  }

  const payload = JSON.parse(rawBody);
  const { withdrawal_id, status, transaction_id, metadata } = payload;

  if (!withdrawal_id || !status) {
    return new Response(JSON.stringify({ error: "Missing withdrawal_id or status" }), { status: 400 });
  }

  const { data: withdrawal, error: fetchError } = await supabase
    .from("withdrawals")
    .select("*")
    .eq("id", withdrawal_id)
    .single();

  if (fetchError || !withdrawal) {
    return new Response(JSON.stringify({ error: "Withdrawal not found" }), { status: 404 });
  }

  // Check for duplicate webhook
  if (withdrawal.status === status && withdrawal.provider_transaction_id === transaction_id) {
    return new Response(JSON.stringify({ acknowledged: true }), { status: 200 });
  }

  // Map MarzPay status
  let newStatus = status === "completed" ? "completed" : status === "failed" ? "failed" : withdrawal.status;

  // Update withdrawal record
  await supabase
    .from("withdrawals")
    .update({
      status: newStatus,
      provider_transaction_id: transaction_id || withdrawal.provider_transaction_id,
      provider_response: payload,
      processed_at: newStatus === "completed" ? new Date().toISOString() : null,
      updated_at: new Date().toISOString(),
    })
    .eq("id", withdrawal_id);

  // Handle completion or failure
  if (newStatus === "completed" && withdrawal.status !== "completed") {
    const { data: prof } = await supabase
      .from("professional_profiles")
      .select("user_id")
      .eq("id", withdrawal.professional_id)
      .single();
    await completeWithdrawal(withdrawal_id, withdrawal.professional_id, prof.user_id, withdrawal.amount_requested_ugx);
  } else if (newStatus === "failed" && withdrawal.status === "processing") {
    await reverseFundReservation(withdrawal_id, withdrawal.professional_id, withdrawal.amount_requested_ugx);

    // Notify user of failure
    const { data: prof } = await supabase
      .from("professional_profiles")
      .select("user_id")
      .eq("id", withdrawal.professional_id)
      .single();
    await supabase.from("notifications").insert({
      user_id: prof.user_id,
      notification_type: "withdrawal_failed",
      title: "Withdrawal Failed",
      message: `Your withdrawal request failed. Funds have been returned to your available balance.`,
      related_id: withdrawal_id,
    });
  }

  return new Response(JSON.stringify({ acknowledged: true }), { status: 200 });
}

// ============================================================================
// ROUTER
// ============================================================================

serve(async (req: Request) => {
  const url = new URL(req.url);
  // Normalise path: strip the /withdrawal prefix Supabase Gateway injects, e.g.
  //   /withdrawal/request-withdrawal -> /request-withdrawal
  //   /request-withdrawal            -> /request-withdrawal (direct invocation)
  const pathname = url.pathname.replace(/^\/withdrawal/, "") || "/";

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
    if (pathname === "/request-withdrawal" && req.method === "POST") {
      return await requestWithdrawal(req);
    } else if (pathname === "/verify-withdrawal" && req.method === "GET") {
      return await verifyWithdrawal(req);
    } else if (pathname === "/withdrawal-webhook" && req.method === "POST") {
      return await withdrawalWebhook(req);
    } else {
      return new Response(JSON.stringify({ error: "Not found", path: pathname }), { status: 404 });
    }
  } catch (error) {
    console.error("Unhandled error:", error);
    return new Response(JSON.stringify({ error: "Internal server error" }), { status: 500 });
  }
});

