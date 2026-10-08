import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_theme.dart';
import '../services/auth_provider.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _isSubmitting = false;

  void _showErrorDialog({
    required String error,
    required VoidCallback onRetry,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Registration Failed',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          error,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onRetry();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _selectRole(String selectedRole, String displayNameRole) async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, String>?;
    
    // Fallbacks if user navigated here directly without register page
    final email = args?['email'] ?? 'testuser@muks.com';
    final password = args?['password'] ?? '123456';
    final name = args?['name'] ?? 'David';
    final phone = args?['phone'] ?? '+256 701 234567';

    if (selectedRole == 'customer') {
      setState(() {
        _isSubmitting = true;
      });

      final authProvider = context.read<AuthProvider>();
      final success = await authProvider.register(
        email,
        password,
        name,
        'customer',
      );

      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });

        if (success) {
          Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
        } else {
          _showErrorDialog(
            error: authProvider.errorMessage ??
                'Registration failed. Please check your credentials and internet connection.',
            onRetry: () => _selectRole(selectedRole, displayNameRole),
          );
        }
      }
    } else if (selectedRole == 'admin' || email.toLowerCase().contains('admin')) {
      setState(() {
        _isSubmitting = true;
      });

      final authProvider = context.read<AuthProvider>();
      final success = await authProvider.register(
        email,
        password,
        name,
        'admin',
      );

      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });

        if (success) {
          Navigator.pushNamedAndRemoveUntil(context, '/admin', (route) => false);
        } else {
          _showErrorDialog(
            error: authProvider.errorMessage ??
                'Admin registration failed. Please check your credentials.',
            onRetry: () => _selectRole('admin', 'Admin'),
          );
        }
      }
    } else {
      // Direct professional to submit their ERA permit license & NIRA NIN
      Navigator.pushNamed(
        context,
        '/era-verification',
        arguments: {
          'name': name,
          'email': email,
          'password': password,
          'phone': phone,
          'role': selectedRole,
          'roleName': displayNameRole,
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface, size: 24),
        ),
      ),
      body: SafeArea(
        child: _isSubmitting
            ? const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.containerPadding,
                  vertical: 16.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Text(
                      'Choose Your Role',
                      style: AppTextStyles.headlineLarge.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Select the option that best describes you',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    // 1. Client Card
                    _buildRoleCard(
                      title: "I'm a Client",
                      subtitle: "I need electrical services",
                      icon: Icons.person_rounded,
                      iconColor: Colors.white,
                      circleBgColor: AppColors.primary,
                      onTap: () => _selectRole('customer', 'Customer'),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 2. Electrician Card
                    _buildRoleCard(
                      title: "I'm an Electrician",
                      subtitle: "Offer electrical installation services",
                      icon: Icons.bolt_rounded,
                      iconColor: Colors.white,
                      circleBgColor: const Color(0xFFFABD00),
                      onTap: () => _selectRole('electrician', 'Electrician'),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 3. Technician Card
                    _buildRoleCard(
                      title: "I'm a Technician",
                      subtitle: "Offer technical support services",
                      icon: Icons.build_rounded,
                      iconColor: Colors.white,
                      circleBgColor: const Color(0xFF4CAF50),
                      onTap: () => _selectRole('technician', 'Technician'),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 4. Electrical Engineer Card
                    _buildRoleCard(
                      title: "I'm an Electrical Engineer",
                      subtitle: "Offer engineering solutions",
                      icon: Icons.engineering_rounded,
                      iconColor: Colors.white,
                      circleBgColor: const Color(0xFF9C27B0),
                      onTap: () => _selectRole('engineer', 'Engineer'),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 5. Administrator Card
                    _buildRoleCard(
                      title: "I'm a Platform Admin",
                      subtitle: "System administrator & platform management",
                      icon: Icons.admin_panel_settings_rounded,
                      iconColor: Colors.white,
                      circleBgColor: const Color(0xFF1E293B),
                      onTap: () => _selectRole('admin', 'Admin'),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color circleBgColor,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: AppColors.outlineVariant.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Row(
            children: [
              // Icon Circle
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: circleBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              // Text Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              // Chevron
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
