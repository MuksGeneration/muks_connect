import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_theme.dart';
import '../services/data_service.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  String _activeTab = 'All';
  final List<String> _tabs = ['All', 'Pending', 'Accepted', 'Completed', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DataService>().fetchRealData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dataService = context.watch<DataService>();
    final filteredRequests = dataService.getRequestsByStatus(_activeTab);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: Drawer(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
        ),
        child: Container(
          color: AppColors.background,
          child: SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, Color(0xFF0D63D9)],
                    ),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.person_rounded, color: AppColors.primary, size: 26),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'MUKS CONNECT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.home_rounded, color: AppColors.primary),
                  title: const Text('Home'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushReplacementNamed(context, '/home');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.assignment_rounded, color: AppColors.primary),
                  title: const Text('My Requests'),
                  onTap: () => Navigator.pop(context),
                ),
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
                  title: const Text('Profile'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/profile');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, Color(0xFF0D63D9)],
            ),
          ),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
          ),
        ),
        title: const Text(
          'My Requests',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Tabs
          Container(
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _tabs.map((tab) {
                  final isActive = _activeTab == tab;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _activeTab = tab;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: isActive ? AppColors.primary : Colors.transparent,
                            width: 2.0,
                          ),
                        ),
                      ),
                      child: Text(
                        tab,
                        style: TextStyle(
                          color: isActive ? AppColors.primary : AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Requests List
          Expanded(
            child: filteredRequests.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 64,
                          color: AppColors.onSurfaceVariant.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No requests found in this category',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding),
                    itemCount: filteredRequests.length,
                    itemBuilder: (context, index) {
                      final req = filteredRequests[index];
                      return _buildRequestCard(context, req);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(BuildContext context, ServiceRequest req) {
    IconData statusIcon;
    Color statusIconColor;
    Color statusIconBgColor;

    Color tagBgColor;
    Color tagTextColor;

    switch (req.status) {
      case 'Pending':
        statusIcon = Icons.access_time_rounded;
        statusIconColor = const Color(0xFFE69A00);
        statusIconBgColor = const Color(0xFFFFF7E6);
        tagBgColor = const Color(0xFFFEF5E7);
        tagTextColor = const Color(0xFFE69A00);
        break;
      case 'Accepted':
        statusIcon = Icons.check_circle_outline_rounded;
        statusIconColor = const Color(0xFF4CAF50);
        statusIconBgColor = const Color(0xFFEAFAF1);
        tagBgColor = const Color(0xFFEAFAF1);
        tagTextColor = const Color(0xFF4CAF50);
        break;
      case 'Completed':
        statusIcon = Icons.home_repair_service_outlined;
        statusIconColor = AppColors.primary;
        statusIconBgColor = const Color(0xFFEBF5FB);
        tagBgColor = const Color(0xFFEBF5FB);
        tagTextColor = AppColors.primary;
        break;
      case 'Cancelled':
      default:
        statusIcon = Icons.cancel_outlined;
        statusIconColor = Colors.red;
        statusIconBgColor = const Color(0xFFFDEDEC);
        tagBgColor = const Color(0xFFFDEDEC);
        tagTextColor = Colors.red;
        break;
    }

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: AppColors.outlineVariant.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      child: InkWell(
        onTap: () {
          // Navigate to booking tracking details screen
          Navigator.pushNamed(context, '/bookings', arguments: req.id);
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              // Icon Indicator
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusIconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: statusIconColor, size: 22),
              ),
              const SizedBox(width: 16),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.serviceType,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      req.providerName,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      req.date,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              // Status Tag Capsule
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: tagBgColor,
                  borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                ),
                child: Text(
                  req.status,
                  style: TextStyle(
                    color: tagTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
