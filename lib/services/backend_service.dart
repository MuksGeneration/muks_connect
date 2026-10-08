import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

// ============================================================================
// SHARED HELPERS
// ============================================================================

final RegExp _uuidRegex = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Resolve the professional_profiles.id for an auth user id.
/// Returns null when the input is not a UUID (e.g. mock-mode user ids) or no
/// profile exists yet — callers should fall back to mock data in that case.
Future<String?> resolveProfessionalProfileId(
  SupabaseClient supabase,
  String userId,
) async {
  if (_uuidRegex.hasMatch(userId)) {
    try {
      final response = await supabase
          .from('professional_profiles')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      return response?['id'] as String?;
    } catch (e) {
      rethrow;
    }
  }
  return null;
}

// ============================================================================
// PAYMENT SERVICE - Server-side payment operations
// ============================================================================

class PaymentService {
  final SupabaseClient supabase;
  final String functionUrl; // Edge function base URL

  PaymentService({
    required this.supabase,
    required this.functionUrl,
  });

  /// Initiate a payment for a job
  /// Returns: {payment_id, checkout_url, transaction_id, amount_ugx}
  Future<Map<String, dynamic>> createPaymentIntent({
    required String jobId,
    required String customerId,
  }) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('$functionUrl/payment-intent'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({
          'job_id': jobId,
          'customer_id': customerId,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['error'] ?? 'Failed to create payment intent');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Verify payment status
  /// Returns: {status, payment}
  Future<Map<String, dynamic>> verifyPayment({
    required String paymentId,
    required String customerId,
  }) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final uri = Uri.parse(
        '$functionUrl/verify-payment?payment_id=$paymentId&customer_id=$customerId',
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to verify payment');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Get payment history for customer
  Future<List<Map<String, dynamic>>> getPaymentHistory({required String customerId}) async {
    try {
      final response = await supabase
          .from('payments')
          .select()
          .eq('customer_id', customerId)
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      rethrow;
    }
  }

  /// Get payment details
  Future<Map<String, dynamic>> getPaymentDetails({required String paymentId}) async {
    try {
      final response = await supabase
          .from('payments')
          .select()
          .eq('id', paymentId)
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }
}

// ============================================================================
// WALLET SERVICE - Professional earnings & balance
// ============================================================================

class WalletService {
  final SupabaseClient supabase;

  WalletService({required this.supabase});

  /// Get professional's wallet balance (server-authoritative).
  /// A missing wallet row (professional with no payments yet) returns zeros;
  /// any other error propagates to the caller.
  Future<Map<String, dynamic>> getWalletBalance({required String professionalId}) async {
    final response = await supabase
        .from('professional_wallet')
        .select()
        .eq('professional_id', professionalId)
        .maybeSingle();

    if (response == null) {
      // Wallet doesn't exist yet; it will be created on first payment
      return {
        'total_earned_ugx': 0.0,
        'platform_commission_ugx': 0.0,
        'available_balance_ugx': 0.0,
        'pending_balance_ugx': 0.0,
        'withdrawn_amount_ugx': 0.0,
      };
    }
    return response;
  }

  /// Get available balance for a professional
  /// This is the amount they can withdraw
  Future<double> getAvailableBalance({required String professionalId}) async {
    final wallet = await getWalletBalance(professionalId: professionalId);
    return (wallet['available_balance_ugx'] ?? 0.0) as double;
  }

  /// Get pending balance (earnings from incomplete jobs)
  Future<double> getPendingBalance({required String professionalId}) async {
    final wallet = await getWalletBalance(professionalId: professionalId);
    return (wallet['pending_balance_ugx'] ?? 0.0) as double;
  }

  /// Get total earnings
  Future<double> getTotalEarnings({required String professionalId}) async {
    final wallet = await getWalletBalance(professionalId: professionalId);
    return (wallet['total_earned_ugx'] ?? 0.0) as double;
  }

  /// Get transaction history (ledger entries for professional)
  Future<List<Map<String, dynamic>>> getTransactionHistory({
    required String professionalId,
    int limit = 100,
  }) async {
    final response = await supabase
        .from('transaction_ledger')
        .select()
        .eq('professional_id', professionalId)
        .order('created_at', ascending: false)
        .limit(limit);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Reconcile wallet from ledger (debug/audit)
  Future<Map<String, dynamic>> reconcileWallet({required String professionalId}) async {
    try {
      final response = await supabase.rpc('reconcile_professional_wallet', params: {
        'p_professional_id': professionalId,
      });

      return response;
    } catch (e) {
      return {'ledger_matches_wallet': false, 'notes': e.toString()};
    }
  }
}

// ============================================================================
// WITHDRAWAL SERVICE - Professional payouts
// ============================================================================

class WithdrawalService {
  final SupabaseClient supabase;
  final String functionUrl;

  WithdrawalService({
    required this.supabase,
    required this.functionUrl,
  });

  /// Request a withdrawal
  /// Returns: {withdrawal_id, status, amount_requested_ugx, transaction_id}
  Future<Map<String, dynamic>> requestWithdrawal({
    required double amountRequestedUgx,
    required String phoneNumber,
    required String accountName,
    String? accountNumber,
    String? bankCode,
  }) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('$functionUrl/request-withdrawal'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({
          'amount_requested_ugx': amountRequestedUgx,
          'payout_details': {
            'phone_number': phoneNumber,
            'account_name': accountName,
            'account_number': accountNumber,
            'bank_code': bankCode,
          },
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['error'] ?? 'Failed to request withdrawal');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Verify withdrawal status
  /// Returns: {status, withdrawal}
  Future<Map<String, dynamic>> verifyWithdrawal({
    required String withdrawalId,
  }) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final uri = Uri.parse(
        '$functionUrl/verify-withdrawal?withdrawal_id=$withdrawalId',
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to verify withdrawal');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Get withdrawal history for professional
  Future<List<Map<String, dynamic>>> getWithdrawalHistory({
    required String professionalId,
    int limit = 50,
  }) async {
    final response = await supabase
        .from('withdrawals')
        .select()
        .eq('professional_id', professionalId)
        .order('requested_at', ascending: false)
        .limit(limit);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Get withdrawal details
  Future<Map<String, dynamic>> getWithdrawalDetails({
    required String withdrawalId,
  }) async {
    try {
      final response = await supabase
          .from('withdrawals')
          .select()
          .eq('id', withdrawalId)
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }
}

// ============================================================================
// JOB SERVICE - Job lifecycle management
// ============================================================================

class JobService {
  final SupabaseClient supabase;

  JobService({required this.supabase});

  /// Create a job from an accepted service request
  Future<Map<String, dynamic>> createJobFromRequest({
    required String serviceRequestId,
    required double acceptedAmountUgx,
  }) async {
    try {
      final response = await supabase.rpc('create_job_from_service_request', params: {
        'p_service_request_id': serviceRequestId,
        'p_accepted_amount_ugx': acceptedAmountUgx,
      });

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Get job details
  Future<Map<String, dynamic>> getJobDetails({required String jobId}) async {
    try {
      final response = await supabase
          .from('jobs')
          .select('*, service_requests(*)')
          .eq('id', jobId)
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Get jobs for professional
  Future<List<Map<String, dynamic>>> getJobsForProfessional({
    required String professionalId,
    String? status,
    int limit = 50,
  }) async {
    var query = supabase
        .from('jobs')
        .select('*, service_requests(*)')
        .eq('professional_id', professionalId);

    if (status != null) {
      query = query.eq('job_status', status);
    }

    final response = await query
        .order('created_at', ascending: false)
        .limit(limit);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Get jobs for customer
  Future<List<Map<String, dynamic>>> getJobsForCustomer({
    required String customerId,
    String? status,
    int limit = 50,
  }) async {
    var query = supabase
        .from('jobs')
        .select('*, service_requests(*)')
        .eq('customer_id', customerId);

    if (status != null) {
      query = query.eq('job_status', status);
    }

    final response = await query
        .order('created_at', ascending: false)
        .limit(limit);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Update job status
  Future<Map<String, dynamic>> updateJobStatus({
    required String jobId,
    required String newStatus,
  }) async {
    try {
      final response = await supabase
          .from('jobs')
          .update({'job_status': newStatus, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', jobId)
          .select()
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Complete a job
  Future<Map<String, dynamic>> completeJob({required String jobId}) async {
    try {
      final response = await supabase.rpc('complete_job', params: {
        'p_job_id': jobId,
      });

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Update professional / technician live location for tracking
  Future<Map<String, dynamic>> updateJobLocation({
    required String jobId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await supabase
          .from('jobs')
          .update({
            'latitude': latitude,
            'longitude': longitude,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', jobId)
          .select()
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Update client service request pinned location
  Future<Map<String, dynamic>> updateRequestLocation({
    required String serviceRequestId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await supabase
          .from('service_requests')
          .update({
            'latitude': latitude,
            'longitude': longitude,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', serviceRequestId)
          .select()
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }
}

// ============================================================================
// VERIFICATION SERVICE - Professional verification
// ============================================================================

class VerificationService {
  final SupabaseClient supabase;
  final String storageBucket = 'verification-documents';

  VerificationService({required this.supabase});

  /// Submit verification application
  Future<Map<String, dynamic>> submitVerification({
    required String professionalId,
  }) async {
    try {
      final response = await supabase
          .from('verification_applications')
          .insert({
            'professional_id': professionalId,
            'status': 'pending',
            'submitted_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Upload verification document
  Future<String> uploadDocument({
    required String applicationId,
    required String documentType,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    try {
      final path = '$applicationId/$documentType/$fileName';

      await supabase.storage.from(storageBucket).uploadBinary(
            path,
            Uint8List.fromList(fileBytes),
            fileOptions: const FileOptions(contentType: 'application/octet-stream'),
          );

      return path;
    } catch (e) {
      rethrow;
    }
  }

  /// Get verification status
  Future<Map<String, dynamic>> getVerificationStatus({
    required String professionalId,
  }) async {
    try {
      final response = await supabase
          .from('professional_profiles')
          .select('verification_status, is_verified, verification_expiry_date')
          .eq('id', professionalId)
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Get verification application details
  Future<Map<String, dynamic>> getApplicationDetails({
    required String applicationId,
  }) async {
    try {
      final response = await supabase
          .from('verification_applications')
          .select('*, verification_documents(*)')
          .eq('id', applicationId)
          .single();

      return response;
    } catch (e) {
      rethrow;
    }
  }
}

// ============================================================================
// REVIEW SERVICE - Customer ratings for professionals
// One review per job (reviews.job_id UNIQUE); inserting a review fires the
// on_review_created trigger which recalculates professional_profiles stats.
// ============================================================================

class ReviewService {
  final SupabaseClient supabase;

  ReviewService({required this.supabase});

  /// Submit a review for a completed job (customer -> professional).
  /// Throws on duplicate (one review per job) or RLS/validation failures.
  Future<Map<String, dynamic>> submitReview({
    required String jobId,
    required String customerId,
    required String professionalId,
    required int rating,
    String? reviewText,
  }) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating must be between 1 and 5');
    }

    final response = await supabase
        .from('reviews')
        .insert({
          'job_id': jobId,
          'customer_id': customerId,
          'professional_id': professionalId,
          'rating': rating,
          if (reviewText != null && reviewText.trim().isNotEmpty)
            'review_text': reviewText.trim(),
        })
        .select()
        .single();

    return response;
  }

  /// Whether the given job has already been reviewed
  Future<bool> hasReview({required String jobId}) async {
    final response =
        await supabase.from('reviews').select('id').eq('job_id', jobId).maybeSingle();
    return response != null;
  }

  /// Recent reviews for a professional, with reviewer display info
  Future<List<Map<String, dynamic>>> getReviewsForProfessional({
    required String professionalId,
    int limit = 20,
  }) async {
    final response = await supabase
        .from('reviews')
        .select('*, users!reviews_customer_id(full_name, profile_image_url)')
        .eq('professional_id', professionalId)
        .order('created_at', ascending: false)
        .limit(limit);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Aggregate stats straight from professional_profiles (kept fresh by the
  /// on_review_created trigger)
  Future<Map<String, dynamic>> getRatingSummary({
    required String professionalId,
  }) async {
    final response = await supabase
        .from('professional_profiles')
        .select('average_rating, total_reviews')
        .eq('id', professionalId)
        .single();

    return response;
  }
}
