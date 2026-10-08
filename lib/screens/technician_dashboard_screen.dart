import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_theme.dart';
import '../constants/supabase_config.dart';
import '../services/auth_provider.dart';
import '../services/backend_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';

class TechnicianDashboardScreen extends StatefulWidget {
  const TechnicianDashboardScreen({super.key});

  @override
  State<TechnicianDashboardScreen> createState() => _TechnicianDashboardScreenState();
}

class _TechnicianDashboardScreenState extends State<TechnicianDashboardScreen> {
  bool _isOnline = false;
  bool _lowDataMode = false;
  bool _isVerified = false;
  String _verificationStatus = 'pending'; // 'not_started', 'pending', 'under_review', 'verified', 'rejected'

  // Real backend mode: incoming requests come from service_requests
  bool get _useBackend => SupabaseConfig.isConfigured;
  bool _isLoadingRequests = false;
  String? _requestsError;

  // Raw service_request rows (backend mode), keyed by request id, so accept /
  // decline can operate on real records while the cards render from the
  // display list below.
  final Map<String, Map<String, dynamic>> _liveRequestRows = {};
  int _unreadNotifications = 0;

  // Live metrics (backend mode); mock strings shown when null
  int? _completedJobsToday;
  double? _earningsTodayUgx;

  // PPE checklist state (reset per dialog)
  bool _glovesChecked = false;
  bool _bootsChecked = false;
  bool _hatChecked = false;
  bool _lotoChecked = false;
  bool _testerChecked = false;

  List<Map<String, String>> _incomingRequests = [
    {
      'id': 'job-1',
      'title': 'Emergency Board Wiring',
      'client': 'David Mukula',
      'location': 'Wandegeya, Kampala',
      'latitude': '0.3340',
      'longitude': '32.5685',
      'payout': 'UGX 85,000',
      'type': 'residential',
    },
    {
      'id': 'job-2',
      'title': 'High-Voltage Transformer Inspection',
      'client': 'Kawanda Grid Substation',
      'location': 'Kawanda, Wakiso',
      'latitude': '0.4182',
      'longitude': '32.5375',
      'payout': 'UGX 450,000',
      'type': 'commercial_hv', // High-Voltage Commercial
    },
  ];

  @override
  void initState() {
    super.initState();
    if (_useBackend) {
      _loadIncomingRequests();
      _subscribeToUnreadNotifications();
    }
  }

  Future<void> _loadIncomingRequests() async {
    setState(() {
      _isLoadingRequests = true;
      _requestsError = null;
    });
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) throw Exception('Not signed in');

      final profileId = await resolveProfessionalProfileId(Supabase.instance.client, userId);
      if (profileId == null) {
        // No professional profile yet (or mock user) — leave mock data visible.
        setState(() => _isLoadingRequests = false);
        return;
      }

      // Check real verification status from professional_profiles
      final profRow = await Supabase.instance.client
          .from('professional_profiles')
          .select('id, is_verified, verification_status')
          .eq('user_id', userId)
          .maybeSingle();

      final bool isVerified = profRow?['is_verified'] == true;
      final String verificationStatus = (profRow?['verification_status'] as String?) ?? 'not_started';

      if (mounted) {
        setState(() {
          _isVerified = isVerified;
          _verificationStatus = verificationStatus;
          if (!isVerified) {
            _isOnline = false;
          }
        });
      }

      await _loadMetrics(profileId);

      final rows = await Supabase.instance.client
          .from('service_requests')
          .select('*, services(name), customer:users(full_name)')
          .eq('professional_id', profileId)
          .eq('status', 'requested')
          .order('created_at', ascending: false)
          .limit(20);

      final liveRows = List<Map<String, dynamic>>.from(rows);
      final display = liveRows.map((row) {
        final amount = row['estimated_amount_ugx'];
        return {
          'id': row['id'] as String,
          'title':
              (row['services']?['name'] as String?) ?? _shortDescription(row['description'] as String?),
          'client': row['customer']?['full_name'] as String? ?? 'Customer',
          'location': row['location'] as String? ?? '',
          'latitude': row['latitude']?.toString() ?? '',
          'longitude': row['longitude']?.toString() ?? '',
          'payout': amount != null ? 'UGX ${NumberFormat('#,###').format((amount as num).toInt())}' : 'Quote pending',
          'type': _isHighVoltage(row['description'] as String?, row['services']?['name'] as String?)
              ? 'commercial_hv'
              : 'residential',
        };
      }).toList();

      setState(() {
        _liveRequestRows
          ..clear()
          ..addEntries(liveRows.map((row) => MapEntry(row['id'] as String, row)));
        _incomingRequests = display;
        _isLoadingRequests = false;
      });
    } catch (e) {
      setState(() {
        _requestsError = e.toString();
        _isLoadingRequests = false;
      });
    }
  }

  /// Today's completed-job count and earnings, from jobs + transaction_ledger.
  /// Failures are non-fatal: metric cards keep showing demo values.
  Future<void> _loadMetrics(String profileId) async {
    try {
      final startOfDayIso =
          DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day).toUtc().toIso8601String();
      final client = Supabase.instance.client;

      final completedJobs = await client
          .from('jobs')
          .select('id')
          .eq('professional_id', profileId)
          .eq('job_status', 'completed')
          .gte('completion_time', startOfDayIso);

      final earnings = await client
          .from('transaction_ledger')
          .select('amount_ugx')
          .eq('professional_id', profileId)
          .eq('transaction_type', 'professional_earning')
          .eq('status', 'completed')
          .gte('created_at', startOfDayIso);

      final total = List<Map<String, dynamic>>.from(earnings)
          .fold<double>(0, (sum, row) => sum + ((row['amount_ugx'] as num?) ?? 0));

      if (!mounted) return;
      setState(() {
        _completedJobsToday = List<Map<String, dynamic>>.from(completedJobs).length;
        _earningsTodayUgx = total;
      });
    } catch (e) {
      debugPrint('Error loading metrics: $e');
    }
  }

  void _subscribeToUnreadNotifications() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    final service = context.read<NotificationService>();
    service.unreadCount(userId: userId).listen((count) {
      if (mounted) setState(() => _unreadNotifications = count);
    });
  }

  static String _shortDescription(String? description) {
    final text = description?.trim();
    if (text == null || text.isEmpty) return 'Service request';
    return text.length <= 48 ? text : '${text.substring(0, 48)}...';
  }

  static bool _isHighVoltage(String? description, String? serviceName) {
    final haystack = '${description ?? ''} ${serviceName ?? ''}'.toLowerCase();
    return haystack.contains('high-voltage') ||
        haystack.contains('high voltage') ||
        haystack.contains('transformer') ||
        haystack.contains('commercial');
  }

  Future<void> _acceptRequest(Map<String, String> job) async {
    if (!_isVerified) {
      _showVerificationRequiredDialog(
        'Admin Approval Required',
        'Your professional credentials must be approved by the platform administrator before you can accept client jobs or receive escrow payments.',
      );
      return;
    }

    if (!_useBackend || !_liveRequestRows.containsKey(job['id'])) {
      Navigator.pushNamed(context, '/bookings');
      return;
    }
    try {
      final row = _liveRequestRows[job['id']]!;
      final amount = (row['estimated_amount_ugx'] as num?)?.toDouble() ?? 0;
      await context.read<JobService>().createJobFromRequest(
            serviceRequestId: job['id']!,
            acceptedAmountUgx: amount,
          );
      if (!mounted) return;
      setState(() => _incomingRequests.removeWhere((r) => r['id'] == job['id']));
      // The RPC flips the request status itself — no extra status write here.
      Navigator.pushNamed(context, '/bookings', arguments: job['id']);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not accept request: $e')),
      );
    }
  }

  Future<void> _declineRequest(Map<String, String> job) async {
    if (!_useBackend || !_liveRequestRows.containsKey(job['id'])) {
      setState(() => _incomingRequests.removeWhere((r) => r['id'] == job['id']));
      return;
    }
    try {
      await Supabase.instance.client
          .from('service_requests')
          .update({
            'status': 'rejected',
            'responded_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', job['id']!);
      if (!mounted) return;
      setState(() => _incomingRequests.removeWhere((r) => r['id'] == job['id']));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not decline request: $e')),
      );
    }
  }

  // B2B Sub-contracting assignments list
  final List<Map<String, String>> _subContractingBoard = [
    {
      'task': 'Install Cable Trays - Area 3',
      'assignedTo': 'Junior Tech: Ssempa Peter',
      'status': 'In Progress',
    },
    {
      'task': 'Earthing Rod Installation',
      'assignedTo': 'Junior Tech: David Mukula',
      'status': 'Completed',
    },
  ];

  void _showPpeChecklistDialog(Map<String, String> job) {
    if (!_isVerified) {
      _showVerificationRequiredDialog(
        'Admin Approval Required',
        'Your professional credentials must be approved by the platform administrator before you can accept client jobs or perform site safety assessments.',
      );
      return;
    }

    // Fresh checklist per job — state must not leak between dialogs
    setState(() {
      _glovesChecked = false;
      _bootsChecked = false;
      _hatChecked = false;
      _lotoChecked = false;
      _testerChecked = false;
    });
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final allChecked = _glovesChecked && _bootsChecked && _hatChecked && _lotoChecked && _testerChecked;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                  SizedBox(width: 8),
                  Text('Mandatory HV PPE Checklist', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        'This is a HIGH-VOLTAGE Commercial project. Safety protocol requires checking and declaring all PPE equipment before accepting.',
                        style: TextStyle(color: Colors.orange.shade900, fontSize: 11, height: 1.3),
                      ),
                    ),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      title: const Text('Flame-Resistant (FR) Arc-Flash Suits / Coveralls', style: TextStyle(fontSize: 12)),
                      value: _glovesChecked,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      onChanged: (val) => setModalState(() => _glovesChecked = val ?? false),
                    ),
                    CheckboxListTile(
                      title: const Text('Insulating Rubber Gloves Class 1 (up to 7.5kV)', style: TextStyle(fontSize: 12)),
                      value: _bootsChecked,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      onChanged: (val) => setModalState(() => _bootsChecked = val ?? false),
                    ),
                    CheckboxListTile(
                      title: const Text('Electrical Hazard (EH) Boots & Hard Hat Face Shield', style: TextStyle(fontSize: 12)),
                      value: _hatChecked,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      onChanged: (val) => setModalState(() => _hatChecked = val ?? false),
                    ),
                    CheckboxListTile(
                      title: const Text('Lockout / Tagout (LOTO) Kit applied to breakers', style: TextStyle(fontSize: 12)),
                      value: _lotoChecked,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      onChanged: (val) => setModalState(() => _lotoChecked = val ?? false),
                    ),
                    CheckboxListTile(
                      title: const Text('Tested dead with approved voltage detector pen', style: TextStyle(fontSize: 12)),
                      value: _testerChecked,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      onChanged: (val) => setModalState(() => _testerChecked = val ?? false),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: allChecked
                      ? () {
                          Navigator.pop(ctx);
                          _acceptRequest(job);
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                  child: const Text('Confirm safety & Accept Job', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddSubcontractDialog() {
    if (!_isVerified) {
      _showVerificationRequiredDialog(
        'Sub-Contracting Restricted',
        'Only verified electrical professionals with an approved ERA license can assign sub-contracting tasks to junior technicians.',
      );
      return;
    }

    final taskController = TextEditingController();
    String juniorName = 'David Mukula';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assign Sub-Contracting Task', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Assign tasks of active blueprints to verified juniors.', style: TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 12),
            TextFormField(
              controller: taskController,
              decoration: const InputDecoration(labelText: 'Task Description (e.g. Earthing rods)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: juniorName,
              decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.all(8)),
              items: const [
                DropdownMenuItem(value: 'David Mukula', child: Text('David Mukula (Residential Class D)')),
                DropdownMenuItem(value: 'Ssempa Peter', child: Text('Ssempa Peter (Residential Class C)')),
                DropdownMenuItem(value: 'Julian Mukono', child: Text('Julian Mukono (Class D)')),
              ],
              onChanged: (val) {
                if (val != null) juniorName = val;
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (taskController.text.isNotEmpty) {
                setState(() {
                  _subContractingBoard.add({
                    'task': taskController.text.trim(),
                    'assignedTo': 'Junior Tech: $juniorName',
                    'status': 'In Progress',
                  });
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Assign Task'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Technician Workspace',
          style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.onSurface),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                onPressed: () => Navigator.pushNamed(context, '/notifications'),
                icon: const Icon(Icons.notifications_none_rounded, color: AppColors.primary),
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _unreadNotifications > 9 ? '9+' : '$_unreadNotifications',
                      style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
            icon: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.containerPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Technician Identity banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 24,
                    backgroundImage: AssetImage('assets/images/avatar_john.png'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${user?.displayName ?? "Alex Mercer"}',
                          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              _isVerified ? Icons.verified_user_rounded : Icons.pending_actions_rounded,
                              color: _isVerified ? const Color(0xFF00875A) : const Color(0xFFFABD00),
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _isVerified
                                    ? 'ERA Verified Professional'
                                    : 'Status: ${_verificationStatus.replaceAll('_', ' ').toUpperCase()} (Approval Required)',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _isVerified ? const Color(0xFF00875A) : const Color(0xFF785900),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Availability Switch
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Switch.adaptive(
                        value: _isOnline,
                        onChanged: (val) {
                          if (!_isVerified) {
                            _showVerificationRequiredDialog(
                              'Online Status Locked',
                              'You cannot go online or receive client service requests until an administrator has reviewed and approved your ERA license and National ID.',
                            );
                            return;
                          }
                          setState(() => _isOnline = val);
                        },
                        activeThumbColor: Colors.green,
                      ),
                      Text(
                        _isOnline ? 'ONLINE' : 'OFFLINE',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: _isOnline ? Colors.green : AppColors.onSurfaceVariant,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Verification Notice Banner (Shown when not verified or pending)
            if (!_isVerified) ...[
              const SizedBox(height: AppSpacing.md),
              _buildVerificationNoticeCard(),
            ],
            const SizedBox(height: AppSpacing.lg),

            // Performance Metrics
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Today\'s Jobs',
                    _completedJobsToday != null
                        ? '$_completedJobsToday Completed'
                        : '3 Completed',
                    Icons.check_circle_outline_rounded,
                    AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildMetricCard(
                    'Today\'s Earnings',
                    _earningsTodayUgx != null
                        ? 'UGX ${NumberFormat('#,###').format(_earningsTodayUgx!.round())}'
                        : 'UGX 245,000',
                    Icons.payments_outlined,
                    AppColors.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Technical Communication & Low-Data Infrastructure Mode Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Low-Data Bundle Saver Mode', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Severely compresses photos and stops map auto-rendering to save mobile data', style: TextStyle(fontSize: 11)),
                    value: _lowDataMode,
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setState(() {
                        _lowDataMode = val;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(_lowDataMode ? 'Low-Data Mode active: compresses image uploads by 90%' : 'Low-Data Mode disabled')),
                      );
                    },
                  ),
                  if (_lowDataMode) ...[
                    const Divider(),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(6)),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt, color: Colors.green, size: 16),
                          const SizedBox(width: 8),
                          Text('Image upload limits: 100KB maximum. UI simplified.', style: TextStyle(color: Colors.green.shade900, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Job Requests Section
            Text(
              'Incoming Service Requests (${_incomingRequests.length})',
              style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpacing.sm),

            if (_isLoadingRequests)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_requestsError != null)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Could not load live requests. $_requestsError',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onErrorContainer, fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: _loadIncomingRequests,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (_incomingRequests.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                alignment: Alignment.center,
                child: const Text('No incoming requests at the moment. Keep status ONLINE.'),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _incomingRequests.length,
                itemBuilder: (context, index) {
                  final job = _incomingRequests[index];
                  final isHV = job['type'] == 'commercial_hv';

                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: isHV ? const Color(0xFFFFFBEA) : AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                      border: Border.all(color: isHV ? const Color(0xFFFFD54F) : AppColors.outlineVariant.withValues(alpha: 0.3), width: isHV ? 1.5 : 1.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      job['title']!,
                                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isHV) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: const Color(0xFFFFD54F), borderRadius: BorderRadius.circular(4)),
                                      child: const Text('HIGH-VOLTAGE', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.black)),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              job['payout']!,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6.0),
                        Text(
                          'Client: ${job['client']!}',
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12.0),
                        ),
                        Row(
                          children: [
                            const Icon(Icons.location_on_rounded, size: 14, color: AppColors.secondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                job['location']!,
                                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12.0),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                final lat = double.tryParse(job['latitude'] ?? '');
                                final lng = double.tryParse(job['longitude'] ?? '');
                                if (lat != null && lng != null) {
                                  LocationService.openGoogleMapsDirections(
                                    destinationLat: lat,
                                    destinationLng: lng,
                                    label: job['title'],
                                  );
                                } else {
                                  final query = Uri.encodeComponent(job['location']!);
                                  launchUrl(
                                    Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.navigation_rounded, size: 12, color: AppColors.primary),
                                    const SizedBox(width: 3),
                                    Text(
                                      'Maps',
                                      style: AppTextStyles.labelMedium.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _declineRequest(job),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.error),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                                  ),
                                ),
                                child: Text('Decline', style: AppTextStyles.labelMedium.copyWith(color: AppColors.error)),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  if (isHV) {
                                    _showPpeChecklistDialog(job);
                                  } else {
                                    _acceptRequest(job);
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isHV ? Colors.amber.shade900 : AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                                  ),
                                  elevation: 0,
                                ),
                                child: Text(isHV ? 'PPE Check & Accept' : 'Accept Job', style: AppTextStyles.labelMedium.copyWith(color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),

            const SizedBox(height: AppSpacing.lg),

            // B2B Corporate Sub-Contracting Assignment Board
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sub-Contracting Boards (B2B)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                IconButton(
                  onPressed: _showAddSubcontractDialog,
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.primary, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: _subContractingBoard.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('No sub-contracted tasks assigned. Tap + to delegate tasks.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _subContractingBoard.length,
                      itemBuilder: (context, index) {
                        final task = _subContractingBoard[index];
                        return Material(
                          color: Colors.transparent,
                          child: ListTile(
                            title: Text(task['task']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            subtitle: Text(task['assignedTo']!, style: const TextStyle(fontSize: 11)),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: task['status'] == 'Completed' ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                task['status']!,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: task['status'] == 'Completed' ? Colors.green : Colors.orange,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Profile & Payment Quick Links
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/earnings'),
                    icon: const Icon(Icons.wallet, color: Colors.white),
                    label: const Text('My Wallet'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.defaultValue)),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      // Switch to Client View
                      Navigator.pushReplacementNamed(context, '/home');
                    },
                    icon: const Icon(Icons.person, color: AppColors.primary),
                    label: const Text('Client View'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.defaultValue)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTextStyles.labelMedium.copyWith(color: AppColors.onSurfaceVariant, fontSize: 10.0),
          ),
          const SizedBox(height: 4.0),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold, fontSize: 16.0),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationNoticeCard() {
    final isRejected = _verificationStatus == 'rejected';
    final isNotStarted = _verificationStatus == 'not_started';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isRejected ? const Color(0xFFFFF1F0) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isRejected ? AppColors.error.withValues(alpha: 0.3) : const Color(0xFFFDE68A),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isRejected
                    ? Icons.cancel_outlined
                    : isNotStarted
                        ? Icons.upload_file_outlined
                        : Icons.hourglass_top_rounded,
                color: isRejected ? AppColors.error : const Color(0xFFB45309),
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isNotStarted
                      ? 'ERA PERMIT & ID REQUIRED'
                      : isRejected
                          ? 'APPLICATION NOT APPROVED'
                          : 'PENDING ADMIN APPROVAL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                    color: isRejected ? AppColors.error : const Color(0xFF92400E),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isRejected
                      ? AppColors.error.withValues(alpha: 0.12)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _verificationStatus.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isRejected ? AppColors.error : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isNotStarted
                ? 'You have registered successfully! Before you can go online, receive client requests, or accept jobs, you must upload your ERA permit license and National ID for platform approval.'
                : isRejected
                    ? 'Your verification application was not approved by the administrator. Please review your credentials and re-submit valid certification.'
                    : 'Your ERA permit and National ID have been submitted and are being reviewed by the platform administrator. You will be able to go online and accept jobs once approved (typically within 24 hours).',
            style: TextStyle(
              fontSize: 12,
              color: isRejected ? AppColors.error : const Color(0xFF78350F),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          if (isNotStarted || isRejected)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/era-verification');
                },
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: const Text('Upload Verification Documents'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _checkVerificationStatus,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh Status'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF92400E),
                      side: const BorderSide(color: Color(0xFFFCD34D)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/era-verification');
                    },
                    icon: const Icon(Icons.file_copy_outlined, size: 16),
                    label: const Text('View Documents'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF92400E),
                      side: const BorderSide(color: Color(0xFFFCD34D)),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _checkVerificationStatus() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final profRow = await Supabase.instance.client
          .from('professional_profiles')
          .select('id, is_verified, verification_status')
          .eq('user_id', userId)
          .maybeSingle();

      final bool isVerified = profRow?['is_verified'] == true;
      final String verificationStatus = (profRow?['verification_status'] as String?) ?? 'not_started';

      if (!mounted) return;
      setState(() {
        _isVerified = isVerified;
        _verificationStatus = verificationStatus;
        if (!isVerified) {
          _isOnline = false;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isVerified
                ? 'Credentials approved! All features are now unlocked.'
                : 'Verification status: ${verificationStatus.replaceAll('_', ' ').toUpperCase()} (Pending admin review)',
          ),
          backgroundColor: isVerified ? const Color(0xFF00875A) : const Color(0xFFD97706),
        ),
      );
    } catch (e) {
      debugPrint('Error checking verification status: $e');
    }
  }

  void _showVerificationRequiredDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.lock_outline_rounded, color: AppColors.error, size: 24),
            const SizedBox(width: 8),
            Flexible(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: const TextStyle(fontSize: 13, height: 1.4)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Account Status: ${_verificationStatus.replaceAll('_', ' ').toUpperCase()}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Dismiss'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, '/era-verification');
            },
            child: Text(
              _verificationStatus == 'not_started' || _verificationStatus == 'rejected'
                  ? 'Upload Documents'
                  : 'View Application',
            ),
          ),
        ],
      ),
    );
  }
}
