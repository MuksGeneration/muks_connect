import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_theme.dart';
import '../constants/supabase_config.dart';
import '../services/auth_provider.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _isUploadingAvatar = false;

  /// Lets the user pick a photo from the gallery and upload it to Supabase Storage.
  Future<void> _changeProfilePhoto() async {
    final picker = ImagePicker();

    // Show action sheet: camera vs gallery
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Change Profile Photo',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: AppColors.primary),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null) return;

    final XFile? image = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 800,
    );

    if (image == null) return;

    setState(() => _isUploadingAvatar = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.uid;

      if (userId == null) throw Exception('Not authenticated');

      String? publicUrl;

      if (SupabaseConfig.isConfigured) {
        final client = Supabase.instance.client;
        final bytes = await image.readAsBytes();
        final ext = image.name.split('.').last.toLowerCase();
        final path = 'avatars/$userId/profile.$ext';

        await client.storage
            .from('profile-images')
            .uploadBinary(path, bytes,
                fileOptions: FileOptions(
                  upsert: true,
                  contentType: 'image/$ext',
                ));

        publicUrl = client.storage.from('profile-images').getPublicUrl(path);

        // Update user metadata so the avatar persists across sessions
        await client.auth.updateUser(
          UserAttributes(data: {'avatar_url': publicUrl}),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(SupabaseConfig.isConfigured
                ? 'Profile photo updated!'
                : 'Photo selected (will sync when connected)'),
            backgroundColor: const Color(0xFF4CAF50),
          ),
        );
        // Re-initialize auth to refresh user metadata
        authProvider.initializeAuth();
      }
    } catch (e) {
      debugPrint('Avatar upload error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Profile Settings',
          style: AppTextStyles.titleLarge.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.containerPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ─── Avatar + Identity Card ───────────────────────────────────
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                    color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Column(
                children: [
                  // Tappable avatar with upload overlay
                  GestureDetector(
                    onTap: _changeProfilePhoto,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primary, width: 2.0),
                            image: user?.avatarUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(user!.avatarUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: _isUploadingAvatar
                              ? const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : user?.avatarUrl == null
                                  ? const Icon(
                                      Icons.person_rounded,
                                      size: 54,
                                      color: AppColors.outline,
                                    )
                                  : null,
                        ),
                        // Camera edit badge
                        Container(
                          padding: const EdgeInsets.all(5.0),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap photo to change',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    user?.displayName ?? 'Anonymous User',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 4.0),
                    decoration: BoxDecoration(
                      color: user?.role == 'technician'
                          ? AppColors.primaryFixed.withValues(alpha: 0.6)
                          : AppColors.secondaryFixed.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      user?.role == 'technician' ? 'VERIFIED ELECTRICIAN' : 'CUSTOMER',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: user?.role == 'technician'
                            ? AppColors.onPrimaryFixedVariant
                            : AppColors.onSecondaryFixedVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // ─── Account Information ──────────────────────────────────────
            Text(
              'Account Information',
              style: AppTextStyles.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildInfoTile(
                Icons.email_outlined, 'Email Address', user?.email ?? 'Not available'),
            _buildInfoTile(
                Icons.phone_outlined, 'Phone Number', user?.phoneNumber ?? 'Not set'),
            _buildInfoTile(
                Icons.location_on_outlined, 'Location', 'Kampala, Uganda'),

            const SizedBox(height: AppSpacing.xl),

            // ─── Settings & Tools ─────────────────────────────────────────
            Text(
              'Settings & Tools',
              style: AppTextStyles.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            if (user != null) ...[
              Card(
                elevation: 0,
                color: AppColors.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                  side: BorderSide(
                      color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: ListTile(
                  leading: const Icon(Icons.dashboard_outlined,
                      color: AppColors.primary),
                  title: Text(
                    user.role == 'technician'
                        ? 'Switch to Client App'
                        : 'Switch to Technician App',
                    style: AppTextStyles.bodyMedium
                        .copyWith(fontWeight: FontWeight.bold),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppColors.outline),
                  onTap: () {
                    if (user.role == 'technician') {
                      Navigator.pushReplacementNamed(context, '/home');
                    } else {
                      Navigator.pushReplacementNamed(
                          context, '/technician-dashboard');
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            Card(
              elevation: 0,
              color: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                side: BorderSide(
                    color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: ListTile(
                leading:
                    const Icon(Icons.help_outline, color: AppColors.outline),
                title: Text('Help & Support', style: AppTextStyles.bodyMedium),
                trailing: const Icon(Icons.chevron_right,
                    color: AppColors.outline),
                onTap: () => Navigator.pushNamed(context, '/support'),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            // ─── Logout ───────────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () async {
                await authProvider.signOut();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, '/login');
                }
              },
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              label: Text(
                'Logout Account',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                side: const BorderSide(color: AppColors.error, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 2.0),
                Text(
                  value,
                  style: AppTextStyles.bodyMedium
                      .copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
