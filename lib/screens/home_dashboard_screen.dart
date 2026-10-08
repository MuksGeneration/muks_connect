import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_theme.dart';
import '../services/auth_provider.dart';
import '../services/data_service.dart';
import 'my_requests_screen.dart';
import 'user_profile_screen.dart';
import 'communication_screens.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  int _currentIndex = 0;

  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = [
      const _ClientHomeTab(),
      const MyRequestsScreen(),
      const MessagesScreen(),
      const UserProfileScreen(),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DataService>().fetchRealData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _tabs[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: AppColors.outlineVariant.withValues(alpha: 0.3),
              width: 1.0,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home, color: AppColors.primary),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment, color: AppColors.primary),
              label: 'Requests',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              activeIcon: Icon(Icons.chat_bubble_rounded, color: AppColors.primary),
              label: 'Messages',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _ClientHomeTab extends StatelessWidget {
  const _ClientHomeTab();

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final dataService = context.watch<DataService>();

    final displayName = authProvider.user?.displayName.split(' ')[0] ?? 'David';
    final topRated = dataService.providers.take(2).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: _buildDrawer(context, displayName),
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
          'MUKS CONNECT',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            fontSize: 18,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: () => Navigator.pushNamed(context, '/notifications'),
              icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 24),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.all(AppSpacing.containerPadding),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Hello, $displayName',
                        style: AppTextStyles.titleLarge.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '👋',
                        style: TextStyle(fontSize: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'What service do you need today?',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding, vertical: 12.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                  border: Border.all(
                    color: AppColors.outlineVariant.withValues(alpha: 0.3),
                    width: 1.0,
                  ),
                ),
                child: TextField(
                  readOnly: true,
                  onTap: () {
                    Navigator.pushNamed(context, '/provider-list', arguments: 'Electricians');
                  },
                  decoration: InputDecoration(
                    hintText: 'Search for professionals...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    suffixIcon: Icon(
                      Icons.search,
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                      size: 20,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
                  ),
                ),
              ),
            ),

            // Emergency Dispatch Button Card (Ugandan localized)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding, vertical: 4.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFBA1A1A), Color(0xFFFF5449)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFBA1A1A).withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => const EmergencyDispatchSheet(),
                      );
                    },
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              color: Colors.white24,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.bolt_rounded,
                              color: Color(0xFFFFDF9E),
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'EMERGENCY DISPATCH',
                                  style: AppTextStyles.bodyLarge.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Sparking wires, smoke, or hazards? 1-Tap matches nearest electrician.',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Categories Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Categories',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, '/provider-list', arguments: 'Electricians');
                        },
                        child: Text(
                          'View all',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // Electricians
                      Expanded(
                        child: _buildCategoryCard(
                          context: context,
                          label: 'Electricians',
                          icon: Icons.electric_bolt_rounded,
                          bgColor: const Color(0xFFFFF7E6),
                          iconColor: const Color(0xFFFABD00),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Technicians
                      Expanded(
                        child: _buildCategoryCard(
                          context: context,
                          label: 'Technicians',
                          icon: Icons.build_rounded,
                          bgColor: const Color(0xFFEAFAF1),
                          iconColor: const Color(0xFF4CAF50),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Engineers
                      Expanded(
                        child: _buildCategoryCard(
                          context: context,
                          label: 'Engineers',
                          icon: Icons.engineering_rounded,
                          bgColor: const Color(0xFFF5EEF8),
                          iconColor: const Color(0xFF9C27B0),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Top Rated Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Top Rated Professionals',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, '/provider-list', arguments: 'Electricians');
                        },
                        child: Text(
                          'View all',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: topRated.length,
                    itemBuilder: (context, index) {
                      final provider = topRated[index];
                      return _buildProviderListItem(context, provider);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, String displayName) {
    return Drawer(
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
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person_rounded, color: AppColors.primary, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: AppTextStyles.titleLarge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Premium client',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildDrawerTile(context, Icons.home_rounded, 'Home', () => Navigator.pop(context)),
              _buildDrawerTile(context, Icons.assignment_rounded, 'My Requests', () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/bookings');
              }),
              _buildDrawerTile(context, Icons.chat_bubble_outline_rounded, 'Messages', () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/messages');
              }),
              _buildDrawerTile(context, Icons.person_outline_rounded, 'Profile', () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/profile');
              }),
              const Spacer(),
              Divider(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
              _buildDrawerTile(context, Icons.help_outline_rounded, 'Support', () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/support');
              }),
              _buildDrawerTile(context, Icons.logout_rounded, 'Sign out', () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, '/onboarding');
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerTile(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          label,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildCategoryCard({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: AppColors.outlineVariant.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, '/provider-list', arguments: label);
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20.0),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProviderListItem(BuildContext context, ElectricalProvider provider) {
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
          Navigator.pushNamed(context, '/technician-profile', arguments: provider.id);
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: AssetImage(provider.avatarAsset),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.name,
                      style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      provider.specialty,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on, color: AppColors.onSurfaceVariant.withValues(alpha: 0.5), size: 12),
                        const SizedBox(width: 4),
                        Text(
                          provider.location,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFFABD00), size: 16),
                  const SizedBox(width: 4),
                  Text(
                    provider.rating.toString(),
                    style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '(${provider.reviewsCount})',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Stateful Bottom Sheet for Emergency Dispatch (Ugandan localized)
class EmergencyDispatchSheet extends StatefulWidget {
  const EmergencyDispatchSheet({super.key});

  @override
  State<EmergencyDispatchSheet> createState() => _EmergencyDispatchSheetState();
}

class _EmergencyDispatchSheetState extends State<EmergencyDispatchSheet> {
  int _step = 1; // 1: Form, 2: Scanning, 3: Matched
  String _selectedHazard = 'Sparking wires or outlet';
  
  final TextEditingController _districtController = TextEditingController(text: 'Kampala');
  final TextEditingController _divisionController = TextEditingController(text: 'Kawanda');
  final TextEditingController _zoneController = TextEditingController(text: 'Kagoma Village');
  final TextEditingController _landmarkController = TextEditingController(text: 'Next to Total Energies Petrol Station');

  final List<String> _hazards = [
    'Sparking wires or outlet',
    'Smell of burning cables',
    'Electric shocks from appliances',
    'Partial blackout with buzzing sound',
    'Total household electrical failure',
  ];

  @override
  void dispose() {
    _districtController.dispose();
    _divisionController.dispose();
    _zoneController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  void _startDispatch() {
    setState(() {
      _step = 2; // Transition to Scanning
    });
    
    // Simulate finding closest electrician after 2.5 seconds
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() {
          _step = 3; // Transition to Matched
        });
      }
    });
  }

  void _triggerMaskedCall() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.vpn_key_rounded, color: AppColors.primary, size: 26),
            SizedBox(width: 8),
            Text('Secure Masked Call'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Muks Connect privacy shield is active.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Your mobile number is hidden. Dialing Joseph Kato (+256 772 901234) through our secure telecom bridge.\n\nCarrier fees may apply.',
              style: TextStyle(fontSize: 13, height: 1.3),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Dialing via secure masked gateway...')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            icon: const Icon(Icons.phone_forwarded_rounded, size: 18),
            label: const Text('Call Now'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Make dialog push up when keyboard is visible
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Notch Handle
            Center(
              child: Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (_step == 1) ...[
              // Step 1: Input form
              Row(
                children: [
                  const Icon(Icons.bolt, color: Color(0xFFBA1A1A), size: 28),
                  const SizedBox(width: 8),
                  Text(
                    'Emergency Dispatch Setup',
                    style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFFBA1A1A)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Matches you instantly with the nearest verified Class D/C electrician. Escrow locks automatically.',
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant, height: 1.3),
              ),
              const SizedBox(height: 16),

              // Hazard selector
              const Text('Select Hazard Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedHazard,
                decoration: _buildInputDecoration(),
                items: _hazards.map((h) {
                  return DropdownMenuItem(value: h, child: Text(h, style: const TextStyle(fontSize: 13)));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedHazard = val;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Village location inputs
              const Text('Emergency Location (Uganda Village-Level)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _districtController,
                      style: AppTextStyles.bodyMedium,
                      decoration: _buildInputDecoration(hintText: 'District'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _divisionController,
                      style: AppTextStyles.bodyMedium,
                      decoration: _buildInputDecoration(hintText: 'Division'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _zoneController,
                style: AppTextStyles.bodyMedium,
                decoration: _buildInputDecoration(hintText: 'Zone / Village / Cell'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _landmarkController,
                style: AppTextStyles.bodyMedium,
                maxLines: 2,
                decoration: _buildInputDecoration(hintText: 'Nearby Landmark (e.g. opposite local market, green gate)'),
              ),
              const SizedBox(height: 24),

              // Submit emergency button
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _startDispatch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFBA1A1A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('DISPATCH CERTIFIED ELECTRICIAN NOW', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ] else if (_step == 2) ...[
              // Step 2: Scanning screen
              const SizedBox(height: 40),
              const Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(Color(0xFFBA1A1A)),
                        strokeWidth: 4,
                      ),
                    ),
                    Icon(Icons.radar_rounded, size: 64, color: Color(0xFFBA1A1A)),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Searching Nearest Electrician...',
                style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFFBA1A1A)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Filtering by Class D/C residential certifications.\nNIRA NIN verify statuses checking...',
                style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
            ] else if (_step == 3) ...[
              // Step 3: Matched Screen
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Color(0xFFE8F5E9), shape: BoxShape.circle),
                    child: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF4CAF50), size: 28),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Electrician Dispatched',
                    style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF4CAF50)),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Professional matched card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundImage: AssetImage('assets/images/avatar_john.png'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Joseph Kato',
                                style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.verified_rounded, color: AppColors.primary, size: 16),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text('Class D Certified (Residential)', style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          const Row(
                            children: [
                              Icon(Icons.star_rounded, color: Color(0xFFFABD00), size: 14),
                              SizedBox(width: 4),
                              Text('4.8 (120 reviews)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _triggerMaskedCall,
                      icon: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.phone_rounded, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Offline SMS engine warning banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF90CAF9)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sms_failed_outlined, color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Offline SMS Engine Enabled',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.onPrimaryFixed),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Status updates mirror automatically via carrier SMS in Kawanda if data drops.',
                            style: TextStyle(fontSize: 10, color: AppColors.onPrimaryFixed.withValues(alpha: 0.8), height: 1.3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Live GPS Professional Tracking Simulator Card
              const Text('Live Tracker (Kato Travel Route)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              Container(
                height: 140,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F4C5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    children: [
                      // Styled Canvas Grid to resemble Kampala Roads
                      CustomPaint(
                        size: const Size(double.infinity, 140),
                        painter: RoadGridPainter(),
                      ),
                      // Positioned Technician Avatar
                      const Positioned(
                        left: 80,
                        top: 40,
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundImage: AssetImage('assets/images/avatar_john.png'),
                            ),
                            Icon(Icons.arrow_drop_down, color: AppColors.primary, size: 14),
                          ],
                        ),
                      ),
                      // Destination Pin
                      const Positioned(
                        right: 80,
                        bottom: 30,
                        child: Column(
                          children: [
                            Icon(Icons.pin_drop, color: Color(0xFFBA1A1A), size: 20),
                            Text('You (Kagoma)', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, backgroundColor: Colors.white70)),
                          ],
                        ),
                      ),
                      // Overlay speed
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          color: Colors.black87,
                          child: const Text('Speed: 25 km/h | ETA: 7 mins', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Real-time Status Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatusButton('Accepted', true),
                  _buildStatusButton('Arrived', false),
                  _buildStatusButton('Started', false),
                  _buildStatusButton('Finished', false),
                ],
              ),
              const SizedBox(height: 24),

              // Close bottom sheet button
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Emergency active. Track updates in Requests tab.')),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Close Tracking Screen', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusButton(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE8F5E9) : Colors.white,
        border: Border.all(color: active ? const Color(0xFF4CAF50) : Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(
            active ? Icons.check_circle : Icons.radio_button_unchecked,
            color: active ? const Color(0xFF4CAF50) : Colors.grey,
            size: 16,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: active ? const Color(0xFF2E7D32) : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}

// Simple Road grid painter for mock Kampala tracking
class RoadGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    // Draw main roads
    canvas.drawLine(const Offset(0, 50), Offset(size.width, 90), paint);
    canvas.drawLine(const Offset(90, 0), Offset(180, size.height), paint);
    canvas.drawLine(const Offset(0, 110), Offset(size.width, 30), paint);

    // Draw dotted travel line of technician
    final dotPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(92, 44);
    path.lineTo(130, 60);
    path.lineTo(150, 80);
    path.lineTo(165, 100);

    canvas.drawPath(path, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
