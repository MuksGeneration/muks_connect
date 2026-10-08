import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  final SupabaseClient supabase;

  AdminService({required this.supabase});

  /// Fetch aggregate metrics for the admin dashboard (Live Supabase)
  Future<Map<String, dynamic>> getPlatformStats() async {
    try {
      // 1. Total users
      final usersRes = await supabase.from('users').select('role');
      final usersList = List<Map<String, dynamic>>.from(usersRes);
      final totalUsers = usersList.length;
      final customerCount = usersList.where((u) => u['role'] == 'customer' || u['role'] == 'client').length;
      final professionalCount = usersList.where((u) => u['role'] == 'technician' || u['role'] == 'electrician' || u['role'] == 'engineer').length;

      // 2. Pending verifications
      final verifRes = await supabase
          .from('verification_applications')
          .select('id')
          .eq('status', 'pending');
      final pendingVerifications = (verifRes as List).length;

      // 3. Disputed jobs
      final disputeRes = await supabase
          .from('jobs')
          .select('id')
          .eq('job_status', 'disputed');
      final activeDisputes = (disputeRes as List).length;

      // 4. Financial totals from ledger
      final ledgerRes = await supabase
          .from('transaction_ledger')
          .select('amount_ugx, fee_amount_ugx, transaction_type, status');
      final ledgerList = List<Map<String, dynamic>>.from(ledgerRes);

      double totalVolumeUgx = 0.0;
      double totalCommissionUgx = 0.0;

      for (final tx in ledgerList) {
        final amount = (tx['amount_ugx'] as num?)?.toDouble() ?? 0.0;
        final fee = (tx['fee_amount_ugx'] as num?)?.toDouble() ?? 0.0;
        if (tx['transaction_type'] == 'payment_escrow') {
          totalVolumeUgx += amount;
        }
        totalCommissionUgx += fee;
      }

      return {
        'total_users': totalUsers,
        'customer_count': customerCount,
        'professional_count': professionalCount,
        'pending_verifications': pendingVerifications,
        'active_disputes': activeDisputes,
        'total_volume_ugx': totalVolumeUgx,
        'total_commission_ugx': totalCommissionUgx,
      };
    } catch (e) {
      debugPrint('AdminService.getPlatformStats error: $e');
      return {
        'total_users': 0,
        'customer_count': 0,
        'professional_count': 0,
        'pending_verifications': 0,
        'active_disputes': 0,
        'total_volume_ugx': 0.0,
        'total_commission_ugx': 0.0,
      };
    }
  }

  /// Get verification applications with applicant details (Live Supabase)
  Future<List<Map<String, dynamic>>> getVerificationApplications({String? status}) async {
    try {
      var query = supabase
          .from('verification_applications')
          .select('*, professional_profiles(*, users(*))');

      if (status != null && status != 'all') {
        query = query.eq('status', status);
      }

      final response = await query.order('submitted_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('AdminService.getVerificationApplications error: $e');
      return [];
    }
  }

  /// Get documents submitted for a verification application with downloadable URLs
  Future<List<Map<String, dynamic>>> getApplicationDocuments(String applicationId) async {
    try {
      final response = await supabase
          .from('verification_documents')
          .select('*')
          .eq('application_id', applicationId);

      final list = List<Map<String, dynamic>>.from(response);

      // Resolve signed URL for each file
      for (final doc in list) {
        final filePath = doc['file_path'] as String?;
        if (filePath != null && filePath.isNotEmpty) {
          try {
            final signedUrl = await supabase.storage
                .from('verification-documents')
                .createSignedUrl(filePath, 3600); // 1 hour validity
            doc['url'] = signedUrl;
          } catch (storageErr) {
            debugPrint('Failed to get signed URL for $filePath: $storageErr');
            doc['url'] = null;
          }
        }
      }

      return list;
    } catch (e) {
      debugPrint('AdminService.getApplicationDocuments error: $e');
      return [];
    }
  }

  /// Approve a professional's verification application
  Future<Map<String, dynamic>> approveVerification(String applicationId, {String? notes}) async {
    try {
      final response = await supabase.rpc('admin_approve_verification', params: {
        'p_application_id': applicationId,
        'p_notes': notes,
      });

      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      debugPrint('AdminService.approveVerification RPC error (trying direct update): $e');
      try {
        await supabase
            .from('verification_applications')
            .update({
              'status': 'approved',
              'admin_notes': notes,
              'reviewed_at': DateTime.now().toIso8601String(),
            })
            .eq('id', applicationId);

        final app = await supabase
            .from('verification_applications')
            .select('professional_id')
            .eq('id', applicationId)
            .single();

        final profId = app['professional_id'];
        await supabase.from('professional_profiles').update({
          'is_verified': true,
          'verification_status': 'verified',
        }).eq('id', profId);

        return {'success': true, 'application_id': applicationId, 'status': 'approved'};
      } catch (fallbackErr) {
        debugPrint('AdminService.approveVerification fallback error: $fallbackErr');
        rethrow;
      }
    }
  }

  /// Reject a professional's verification application
  Future<Map<String, dynamic>> rejectVerification(String applicationId, String reason) async {
    try {
      final response = await supabase.rpc('admin_reject_verification', params: {
        'p_application_id': applicationId,
        'p_reason': reason,
      });

      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      debugPrint('AdminService.rejectVerification RPC error (trying direct update): $e');
      await supabase
          .from('verification_applications')
          .update({
            'status': 'rejected',
            'rejection_reason': reason,
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', applicationId);

      final app = await supabase
          .from('verification_applications')
          .select('professional_id')
          .eq('id', applicationId)
          .single();

      final profId = app['professional_id'];
      await supabase.from('professional_profiles').update({
        'is_verified': false,
        'verification_status': 'rejected',
      }).eq('id', profId);

      return {'success': true, 'application_id': applicationId, 'status': 'rejected'};
    }
  }

  /// Get disputed jobs (Live Supabase)
  Future<List<Map<String, dynamic>>> getDisputedJobs() async {
    try {
      final response = await supabase
          .from('jobs')
          .select('*, customer:users!jobs_customer_id_fkey(*), professional:professional_profiles!jobs_professional_id_fkey(*, users(*))')
          .eq('job_status', 'disputed')
          .order('updated_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('AdminService.getDisputedJobs error: $e');
      return [];
    }
  }

  /// Arbitrate a dispute: release to professional or refund customer
  Future<Map<String, dynamic>> resolveDispute(
    String jobId,
    String resolution, {
    String? notes,
  }) async {
    try {
      final response = await supabase.rpc('admin_resolve_dispute', params: {
        'p_job_id': jobId,
        'p_resolution': resolution,
        'p_notes': notes,
      });

      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      debugPrint('AdminService.resolveDispute RPC error (trying direct update): $e');
      final newJobStatus = resolution == 'release_to_professional' ? 'completed' : 'cancelled';
      final newPayStatus = resolution == 'release_to_professional' ? 'paid' : 'refunded';

      await supabase.from('jobs').update({
        'job_status': newJobStatus,
        'payment_status': newPayStatus,
        'professional_notes': notes,
      }).eq('id', jobId);

      return {'success': true, 'job_id': jobId, 'resolution': resolution};
    }
  }

  /// Get transaction ledger for financial auditing (Live Supabase)
  Future<List<Map<String, dynamic>>> getTransactionLedger({int limit = 50}) async {
    try {
      final response = await supabase
          .from('transaction_ledger')
          .select('*')
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('AdminService.getTransactionLedger error: $e');
      return [];
    }
  }

  /// Get all registered users for management & directory (Live Supabase)
  Future<List<Map<String, dynamic>>> getAllUsers({String? roleFilter, String? search}) async {
    try {
      var query = supabase.from('users').select('*');

      if (roleFilter != null && roleFilter != 'all') {
        query = query.eq('role', roleFilter);
      }

      final response = await query.order('created_at', ascending: false).limit(100);
      List<Map<String, dynamic>> users = List<Map<String, dynamic>>.from(response);

      if (search != null && search.trim().isNotEmpty) {
        final queryLower = search.toLowerCase();
        users = users.where((u) {
          final name = (u['full_name'] as String? ?? '').toLowerCase();
          final email = (u['email'] as String? ?? '').toLowerCase();
          return name.contains(queryLower) || email.contains(queryLower);
        }).toList();
      }

      return users;
    } catch (e) {
      debugPrint('AdminService.getAllUsers error: $e');
      return [];
    }
  }

  /// Update a user's role (e.g. promoting someone to admin)
  Future<void> updateUserRole(String userId, String newRole) async {
    await supabase.from('users').update({'role': newRole}).eq('id', userId);
  }

  /// Realtime channel subscription for all admin tables.
  /// Calls [onDataChanged] whenever changes happen in any admin-relevant table.
  RealtimeChannel subscribeToAdminChanges(void Function() onDataChanged) {
    final channelName = 'admin-live-feed-${DateTime.now().millisecondsSinceEpoch}';
    final channel = supabase.channel(channelName);

    channel
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'users',
        callback: (_) {
          debugPrint('[Realtime Admin] Change detected on public.users');
          onDataChanged();
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'verification_applications',
        callback: (_) {
          debugPrint('[Realtime Admin] Change detected on public.verification_applications');
          onDataChanged();
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'verification_documents',
        callback: (_) {
          debugPrint('[Realtime Admin] Change detected on public.verification_documents');
          onDataChanged();
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'jobs',
        callback: (_) {
          debugPrint('[Realtime Admin] Change detected on public.jobs');
          onDataChanged();
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'transaction_ledger',
        callback: (_) {
          debugPrint('[Realtime Admin] Change detected on public.transaction_ledger');
          onDataChanged();
        },
      )
      .subscribe();

    return channel;
  }

  /// Cleanly unsubscribe a realtime channel
  Future<void> unsubscribe(RealtimeChannel channel) async {
    await supabase.removeChannel(channel);
  }
}
