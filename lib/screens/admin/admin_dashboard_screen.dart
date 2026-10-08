import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_theme.dart';
import '../../services/admin_service.dart';
import '../../services/auth_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final NumberFormat _currencyFormat = NumberFormat('#,##0', 'en_US');

  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _applications = [];
  List<Map<String, dynamic>> _disputes = [];
  List<Map<String, dynamic>> _ledger = [];
  List<Map<String, dynamic>> _users = [];
  RealtimeChannel? _realtimeChannel;
  bool _isRealtimeConnected = false;

  String _verificationFilter = 'pending';
  String _userRoleFilter = 'all';
  final TextEditingController _userSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadAllData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initRealtimeSubscription();
    });
  }

  void _initRealtimeSubscription() {
    try {
      final adminService = context.read<AdminService>();
      _realtimeChannel = adminService.subscribeToAdminChanges(() {
        debugPrint('[AdminDashboard] Realtime event received! Updating UI...');
        if (mounted) {
          _loadAllData(isBackgroundRefresh: true);
        }
      });
      if (mounted) {
        setState(() => _isRealtimeConnected = true);
      }
    } catch (e) {
      debugPrint('[AdminDashboard] Failed to subscribe to Realtime: $e');
    }
  }

  @override
  void dispose() {
    if (_realtimeChannel != null) {
      try {
        context.read<AdminService>().unsubscribe(_realtimeChannel!);
      } catch (e) {
        debugPrint('[AdminDashboard] Error removing realtime channel: $e');
      }
    }
    _tabController.dispose();
    _userSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData({bool isBackgroundRefresh = false}) async {
    if (!isBackgroundRefresh) {
      setState(() => _isLoading = true);
    }
    final adminService = context.read<AdminService>();

    try {
      final stats = await adminService.getPlatformStats();
      final apps = await adminService.getVerificationApplications(status: _verificationFilter);
      final disputes = await adminService.getDisputedJobs();
      final ledger = await adminService.getTransactionLedger();
      final users = await adminService.getAllUsers(
        roleFilter: _userRoleFilter,
        search: _userSearchController.text,
      );

      if (mounted) {
        setState(() {
          _stats = stats;
          _applications = apps;
          _disputes = disputes;
          _ledger = ledger;
          _users = users;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading admin data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 24,
                height: 24,
                errorBuilder: (_, __, ___) => const Icon(Icons.shield, color: AppColors.primary, size: 24),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MUKS CONNECT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  'ADMIN OPERATIONS HUB',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 14),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _isRealtimeConnected
                  ? Colors.greenAccent.withValues(alpha: 0.15)
                  : Colors.amberAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isRealtimeConnected
                    ? Colors.greenAccent.withValues(alpha: 0.8)
                    : Colors.amberAccent.withValues(alpha: 0.8),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _isRealtimeConnected ? Colors.greenAccent : Colors.amberAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _isRealtimeConnected ? 'LIVE REALTIME' : 'SYNCING',
                  style: TextStyle(
                    color: _isRealtimeConnected ? Colors.greenAccent : Colors.amberAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh Data',
            onPressed: () => _loadAllData(),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Sign Out',
            onPressed: () async {
              await authProvider.signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.secondaryContainer,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            const Tab(icon: Icon(Icons.dashboard_outlined, size: 18), text: 'Overview'),
            Tab(
              icon: Badge(
                isLabelVisible: (_stats['pending_verifications'] ?? 0) > 0,
                label: Text('${_stats['pending_verifications'] ?? 0}'),
                backgroundColor: AppColors.secondaryContainer,
                textColor: AppColors.onSecondaryContainer,
                child: const Icon(Icons.verified_user_outlined, size: 18),
              ),
              text: 'Verifications',
            ),
            Tab(
              icon: Badge(
                isLabelVisible: (_stats['active_disputes'] ?? 0) > 0,
                label: Text('${_stats['active_disputes'] ?? 0}'),
                backgroundColor: AppColors.error,
                child: const Icon(Icons.gavel_outlined, size: 18),
              ),
              text: 'Disputes',
            ),
            const Tab(icon: Icon(Icons.account_balance_wallet_outlined, size: 18), text: 'Ledger'),
            const Tab(icon: Icon(Icons.people_alt_outlined, size: 18), text: 'Users'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildVerificationsTab(),
                _buildDisputesTab(),
                _buildLedgerTab(),
                _buildUsersTab(),
              ],
            ),
    );
  }

  // ==========================================================================
  // TAB 1: OVERVIEW
  // ==========================================================================
  Widget _buildOverviewTab() {
    final totalUsers = _stats['total_users'] ?? 0;
    final customerCount = _stats['customer_count'] ?? 0;
    final professionalCount = _stats['professional_count'] ?? 0;
    final pendingVerif = _stats['pending_verifications'] ?? 0;
    final disputes = _stats['active_disputes'] ?? 0;
    final volume = (_stats['total_volume_ugx'] as num?)?.toDouble() ?? 0.0;
    final commission = (_stats['total_commission_ugx'] as num?)?.toDouble() ?? 0.0;

    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Header Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF003C7A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'System Status: LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Uganda National Electrical Professional Marketplace Platform Management',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),

            const Text(
              'PLATFORM FINANCIAL METRICS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: AppColors.outline,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    title: 'Gross Escrow Volume',
                    value: 'UGX ${_currencyFormat.format(volume)}',
                    icon: Icons.payments_outlined,
                    color: AppColors.primary,
                    subtitle: 'Total transacted in platform',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    title: 'Platform Commission',
                    value: 'UGX ${_currencyFormat.format(commission)}',
                    icon: Icons.monetization_on_outlined,
                    color: const Color(0xFF00875A),
                    subtitle: '10% marketplace revenue',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sectionGap),

            const Text(
              'OPERATIONAL QUEUES',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: AppColors.outline,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _tabController.animateTo(1),
                    child: _buildMetricCard(
                      title: 'ERA Verifications',
                      value: '$pendingVerif Pending',
                      icon: Icons.verified_user,
                      color: pendingVerif > 0 ? const Color(0xFFD97706) : AppColors.primary,
                      subtitle: 'Click to review applications',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _tabController.animateTo(2),
                    child: _buildMetricCard(
                      title: 'Active Disputes',
                      value: '$disputes Case${disputes == 1 ? '' : 's'}',
                      icon: Icons.gavel,
                      color: disputes > 0 ? AppColors.error : AppColors.primary,
                      subtitle: 'Click to arbitrate escrow',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sectionGap),

            const Text(
              'USER ECOSYSTEM',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: AppColors.outline,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  _buildUserStatRow(
                    label: 'Total Registered Accounts',
                    value: '$totalUsers',
                    icon: Icons.groups_outlined,
                    color: AppColors.primary,
                  ),
                  const Divider(height: 24),
                  _buildUserStatRow(
                    label: 'Verified & Registered Professionals',
                    value: '$professionalCount',
                    icon: Icons.engineering_outlined,
                    color: const Color(0xFF00875A),
                  ),
                  const Divider(height: 24),
                  _buildUserStatRow(
                    label: 'Clients & Property Owners',
                    value: '$customerCount',
                    icon: Icons.person_outline,
                    color: AppColors.secondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserStatRow({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color),
        ),
      ],
    );
  }

  // ==========================================================================
  // TAB 2: ERA VERIFICATIONS QUEUE
  // ==========================================================================
  Widget _buildVerificationsTab() {
    return Column(
      children: [
        // Filter Bar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Pending', 'pending'),
                const SizedBox(width: 8),
                _buildFilterChip('Approved', 'approved'),
                const SizedBox(width: 8),
                _buildFilterChip('Rejected', 'rejected'),
                const SizedBox(width: 8),
                _buildFilterChip('All', 'all'),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // Applications List
        Expanded(
          child: _applications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.fact_check_outlined, size: 64, color: AppColors.outlineVariant),
                      const SizedBox(height: 16),
                      Text(
                        'No applications in "$_verificationFilter"',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'New professional permits and licenses will appear here.',
                        style: TextStyle(color: AppColors.outline),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _applications.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final app = _applications[index];
                    return _buildApplicationCard(app);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _verificationFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) async {
        if (selected) {
          setState(() => _verificationFilter = value);
          final adminService = context.read<AdminService>();
          final apps = await adminService.getVerificationApplications(status: value);
          if (mounted) setState(() => _applications = apps);
        }
      },
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.onSurface,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    );
  }

  Widget _buildApplicationCard(Map<String, dynamic> app) {
    final prof = app['professional_profiles'] as Map<String, dynamic>?;
    final user = prof?['users'] as Map<String, dynamic>?;
    final name = user?['full_name'] ?? 'Applicant';
    final email = user?['email'] ?? 'N/A';
    final phone = user?['phone_number'] ?? 'N/A';
    final specialty = prof?['specialty'] ?? 'Electrician';
    final licenseClass = prof?['license_class'] ?? 'Standard';
    final status = app['status'] ?? 'pending';
    final submittedAt = app['submitted_at'] != null ? DateTime.tryParse(app['submitted_at']) : null;

    Color statusColor;
    switch (status) {
      case 'approved':
        statusColor = const Color(0xFF00875A);
        break;
      case 'rejected':
        statusColor = AppColors.error;
        break;
      default:
        statusColor = const Color(0xFFD97706);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$email • $phone',
                        style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Specialty', style: TextStyle(fontSize: 11, color: AppColors.outline)),
                      Text(specialty, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('License Class', style: TextStyle(fontSize: 11, color: AppColors.outline)),
                      Text(licenseClass, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                if (submittedAt != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Submitted', style: TextStyle(fontSize: 11, color: AppColors.outline)),
                      Text(
                        DateFormat('d MMM, HH:mm').format(submittedAt),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Review Documents & Decide'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => _openReviewModal(app),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openReviewModal(Map<String, dynamic> app) async {
    final appId = app['id'] as String;
    final adminService = context.read<AdminService>();
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: adminService.getApplicationDocuments(appId),
          builder: (context, snapshot) {
            final docs = snapshot.data ?? [];
            final TextEditingController reasonController = TextEditingController();

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Application Evidence Review',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),

                  const Text(
                    'SUBMITTED VERIFICATION DOCUMENTS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: AppColors.outline,
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (docs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('No documents uploaded for this application.'),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final doc = docs[i];
                          final type = doc['document_type'] ?? 'Permit/Certificate';
                          final path = doc['file_path'] ?? '';
                          final url = doc['url'] as String?;

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: ListTile(
                              leading: const Icon(Icons.description, color: AppColors.primary),
                              title: Text(type.toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text(path, style: const TextStyle(fontSize: 11)),
                              trailing: url != null
                                  ? IconButton(
                                      icon: const Icon(Icons.open_in_new, color: AppColors.primary),
                                      tooltip: 'View Document',
                                      onPressed: () async {
                                        final uri = Uri.parse(url);
                                        if (await canLaunchUrl(uri)) {
                                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                                        }
                                      },
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      labelText: 'Review Notes / Rejection Reason (Optional for approval)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () async {
                            final reason = reasonController.text.trim().isEmpty
                                ? 'Permit does not meet standards'
                                : reasonController.text.trim();
                            await adminService.rejectVerification(appId, reason);
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadAllData();
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Application rejected and user notified.')),
                            );
                          },
                          child: const Text('Reject Application', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00875A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () async {
                            await adminService.approveVerification(
                              appId,
                              notes: reasonController.text.trim(),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadAllData();
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Professional verified successfully! Badge granted.'),
                                backgroundColor: Color(0xFF00875A),
                              ),
                            );
                          },
                          child: const Text('Approve & Verify', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================================================
  // TAB 3: DISPUTES & ARBITRATION
  // ==========================================================================
  Widget _buildDisputesTab() {
    if (_disputes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_outlined, size: 64, color: Color(0xFF00875A)),
            const SizedBox(height: 16),
            const Text(
              'No Active Disputes',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'All client escrow payouts and wiring jobs are running normally.',
              style: TextStyle(color: AppColors.onSurfaceVariant.withValues(alpha: 0.7)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _disputes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final job = _disputes[index];
        final amount = (job['amount_ugx'] as num?)?.toDouble() ?? 0.0;
        final notes = job['professional_notes'] ?? 'No dispute details logged';
        final customer = job['customer'] as Map<String, dynamic>?;
        final customerName = customer?['full_name'] ?? 'Client';
        final prof = job['professional'] as Map<String, dynamic>?;
        final profUser = prof?['users'] as Map<String, dynamic>?;
        final profName = profUser?['full_name'] ?? 'Electrician';

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultValue),
            side: const BorderSide(color: AppColors.errorContainer),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.onErrorContainer),
                          SizedBox(width: 4),
                          Text(
                            'DISPUTED ESCROW',
                            style: TextStyle(
                              color: AppColors.onErrorContainer,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'UGX ${_currencyFormat.format(amount)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Client: $customerName  vs  Electrician: $profName',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    notes,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                        ),
                        onPressed: () => _arbitrateDispute(job['id'], 'refund_customer'),
                        child: const Text('Refund Client'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00875A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _arbitrateDispute(job['id'], 'release_to_professional'),
                        child: const Text('Release Payout'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _arbitrateDispute(String jobId, String resolution) async {
    final adminService = context.read<AdminService>();
    final isRelease = resolution == 'release_to_professional';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isRelease ? 'Release Escrow to Electrician?' : 'Refund Client in Full?'),
        content: Text(
          isRelease
              ? 'This will deduct standard platform commission and deposit the balance into the electrician wallet balance.'
              : 'This will reverse the escrow holding and mark the booking refunded.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isRelease ? const Color(0xFF00875A) : AppColors.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Arbitration', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await adminService.resolveDispute(jobId, resolution);
      _loadAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isRelease ? 'Escrow released to electrician.' : 'Refund issued to client.'),
          ),
        );
      }
    }
  }

  // ==========================================================================
  // TAB 4: FINANCIAL LEDGER
  // ==========================================================================
  Widget _buildLedgerTab() {
    if (_ledger.isEmpty) {
      return const Center(child: Text('No transaction ledger records found.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _ledger.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final tx = _ledger[index];
        final type = tx['transaction_type'] ?? 'transaction';
        final amount = (tx['amount_ugx'] as num?)?.toDouble() ?? 0.0;
        final fee = (tx['fee_amount_ugx'] as num?)?.toDouble() ?? 0.0;
        final status = tx['status'] ?? 'pending';
        final created = tx['created_at'] != null ? DateTime.tryParse(tx['created_at']) : null;

        IconData icon;
        Color color;
        switch (type) {
          case 'payment_escrow':
            icon = Icons.lock_clock;
            color = AppColors.primary;
            break;
          case 'payout_released':
            icon = Icons.check_circle_outline;
            color = const Color(0xFF00875A);
            break;
          case 'commission':
            icon = Icons.toll_outlined;
            color = const Color(0xFFD97706);
            break;
          case 'withdrawal':
            icon = Icons.arrow_outward;
            color = const Color(0xFF6B7280);
            break;
          default:
            icon = Icons.receipt_long;
            color = AppColors.primary;
        }

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(
              type.toString().replaceAll('_', ' ').toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            subtitle: Text(
              'Fee: UGX ${_currencyFormat.format(fee)} • ${created != null ? DateFormat('d MMM y, HH:mm').format(created) : ''}',
              style: const TextStyle(fontSize: 11),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'UGX ${_currencyFormat.format(amount)}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13),
                ),
                Text(
                  status.toString().toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================================================
  // TAB 5: USERS DIRECTORY
  // ==========================================================================
  Widget _buildUsersTab() {
    return Column(
      children: [
        // Search & Role Filter
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: _userSearchController,
                decoration: InputDecoration(
                  hintText: 'Search by user name or email...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _userSearchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _userSearchController.clear();
                            _loadAllData();
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onChanged: (_) => _loadAllData(),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildUserRoleChip('All', 'all'),
                    const SizedBox(width: 6),
                    _buildUserRoleChip('Customers', 'customer'),
                    const SizedBox(width: 6),
                    _buildUserRoleChip('Electricians', 'electrician'),
                    const SizedBox(width: 6),
                    _buildUserRoleChip('Technicians', 'technician'),
                    const SizedBox(width: 6),
                    _buildUserRoleChip('Engineers', 'engineer'),
                    const SizedBox(width: 6),
                    _buildUserRoleChip('Admins', 'admin'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        Expanded(
          child: _users.isEmpty
              ? const Center(child: Text('No users match the criteria.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _users.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final u = _users[index];
                    final name = u['full_name'] ?? 'User';
                    final email = u['email'] ?? 'No email';
                    final role = u['role'] ?? 'customer';

                    Color roleColor;
                    switch (role) {
                      case 'admin':
                        roleColor = AppColors.primary;
                        break;
                      case 'engineer':
                        roleColor = const Color(0xFF7C3AED);
                        break;
                      case 'electrician':
                      case 'technician':
                        roleColor = const Color(0xFF00875A);
                        break;
                      default:
                        roleColor = const Color(0xFF6B7280);
                    }

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: roleColor.withValues(alpha: 0.15),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'U',
                            style: TextStyle(fontWeight: FontWeight.bold, color: roleColor),
                          ),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Text(email, style: const TextStyle(fontSize: 12)),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            role.toUpperCase(),
                            style: TextStyle(
                              color: roleColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildUserRoleChip(String label, String value) {
    final isSelected = _userRoleFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _userRoleFilter = value);
          _loadAllData();
        }
      },
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.onSurface,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
