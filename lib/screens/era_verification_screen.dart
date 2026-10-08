import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_theme.dart';
import '../constants/supabase_config.dart';
import '../services/auth_provider.dart';
import '../services/backend_service.dart';
import 'terms_and_conditions_screen.dart';
import 'privacy_policy_screen.dart';

class EraVerificationScreen extends StatefulWidget {
  const EraVerificationScreen({super.key});

  @override
  State<EraVerificationScreen> createState() => _EraVerificationScreenState();
}

class _EraVerificationScreenState extends State<EraVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _ninController = TextEditingController();
  String _selectedEraClass = 'Class D';

  bool _isUploadingPermit = false;
  bool _isUploadingId = false;
  String? _uploadedPermitName;
  String? _uploadedIdName;
  PlatformFile? _permitFile;
  PlatformFile? _idFile;
  bool _isSubmitting = false;

  final List<Map<String, String>> _eraClasses = [
    {
      'class': 'Class D',
      'label': 'Class D (Residential Installation - up to 240V)',
      'desc': 'Suitable for simple domestic wiring, sockets, lighting, and low-voltage appliances.',
      'badge': 'Residential Class D',
    },
    {
      'class': 'Class C',
      'label': 'Class C (Residential & Commercial - up to 415V)',
      'desc': 'Suitable for multi-phase apartments, shops, and light commercial electrical fittings.',
      'badge': 'Residential Class C',
    },
    {
      'class': 'Class B',
      'label': 'Class B (Medium Voltage Commercial - up to 11kV)',
      'desc': 'Suitable for distribution lines, sub-stations, and high-load industrial machinery.',
      'badge': 'Commercial Class B',
    },
    {
      'class': 'Class A',
      'label': 'Class A (High Voltage Grid & Substation)',
      'desc': 'Suitable for grid transmission lines, heavy manufacturing plants, and power stations.',
      'badge': 'High-Voltage Class A',
    },
    {
      'class': 'Class X',
      'label': 'Class X (Specialist Systems & Switchgear)',
      'desc': 'Specialist certification for solar grids, complex generators, and automated systems.',
      'badge': 'Specialist Class X',
    },
  ];

  @override
  void dispose() {
    _ninController.dispose();
    super.dispose();
  }

  /// Opens file picker for the given document type.
  /// Accepts PDFs and common image formats.
  Future<void> _pickDocument(bool isPermit) async {
    setState(() {
      if (isPermit) { _isUploadingPermit = true; }
      else { _isUploadingId = true; }
    });

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      );

      if (files.isNotEmpty) {
        final file = files.first;
        if (mounted) {
          setState(() {
            if (isPermit) {
              _permitFile = file;
              _uploadedPermitName = file.name;
            } else {
              _idFile = file;
              _uploadedIdName = file.name;
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isPermit
                  ? 'ERA Certificate selected: ${file.name}'
                  : 'National ID selected: ${file.name}'),
              backgroundColor: const Color(0xFF4CAF50),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick file: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          if (isPermit) { _isUploadingPermit = false; }
          else { _isUploadingId = false; }
        });
      }
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_uploadedPermitName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload your ERA permit certificate to proceed.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_uploadedIdName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload your National ID scan to verify identity.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    final name = args?['name'] ?? 'David';
    final email = args?['email'] ?? 'tech@muks.com';
    final password = args?['password'] ?? '123456';
    final role = args?['role'] ?? 'electrician';

    setState(() => _isSubmitting = true);

    final authProvider = context.read<AuthProvider>();

    final displayRole = role.toString().toUpperCase();
    final badgeName =
        _eraClasses.firstWhere((c) => c['class'] == _selectedEraClass)['badge'] ?? 'Verified';
    final nameWithBadge = '$name ($displayRole - $badgeName)';

    final verService = context.read<VerificationService>();
    final success = await authProvider.register(email, password, nameWithBadge, role);

    if (mounted) {
      setState(() => _isSubmitting = false);

      if (success) {
        // Upload real documents to Supabase Storage when configured
        if (SupabaseConfig.isConfigured) {
          try {
            final client = Supabase.instance.client;
            final profProfile = await client
                .from('professional_profiles')
                .select('id')
                .eq('user_id', authProvider.user!.uid)
                .maybeSingle();

            if (profProfile != null) {
              final String profId = profProfile['id'] as String;

              final app = await verService.submitVerification(professionalId: profId);
              final appId = app['id'] as String;

              // Upload ERA permit
              if (_permitFile != null) {
                final permitBytes = await _permitFile!.readAsBytes();
                await verService.uploadDocument(
                  applicationId: appId,
                  documentType: 'era_permit',
                  fileBytes: permitBytes,
                  fileName: _permitFile!.name,
                );
              }

              // Upload National ID
              if (_idFile != null) {
                final idBytes = await _idFile!.readAsBytes();
                await verService.uploadDocument(
                  applicationId: appId,
                  documentType: 'national_id',
                  fileBytes: idBytes,
                  fileName: _idFile!.name,
                );
              }

              // Set status to under_review in profile
              await client.from('professional_profiles').update({
                'verification_status': 'under_review',
                'is_verified': false,
              }).eq('id', profId);
            }
          } catch (e) {
            debugPrint('Error uploading verification documents: $e');
            // Non-fatal — user can re-submit documents later from dashboard
          }
        }

        if (!mounted) return;
        _showPendingReviewDialog(name);
      } else {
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
                  child: Text('Registration Failed', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            content: Text(
              authProvider.errorMessage ??
                  'Unable to complete registration. Please check your network connection and details.',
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
                  _submit();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _showPendingReviewDialog(String name) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.hourglass_top_rounded, color: Color(0xFFFABD00), size: 28),
            SizedBox(width: 8),
            Text('Pending Admin Review'),
          ],
        ),
        content: Text(
          'Thank you, $name!\n\nYour NIRA ID (${_ninController.text}) and $_selectedEraClass permit have been submitted for administrator review.\n\nYou are signed in automatically, but operational features (going online, accepting jobs) will remain locked until the administrator approves your documents.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamedAndRemoveUntil(
                  context, '/technician-dashboard', (route) => false);
            },
            child: const Text('Proceed to Workspace',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final roleName = args?['roleName'] ?? 'Electrician';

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
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                    SizedBox(height: 16),
                    Text('Submitting credentials & uploading documents…',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.containerPadding),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Card
                      Container(
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primary.withValues(alpha: 0.8)
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.shield_rounded,
                                    color: Color(0xFFFABD00), size: 32),
                                SizedBox(width: 12),
                                Text(
                                  'ERA & Identity Portal',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Submit your credentials to obtain the verification badge for $roleName services in Uganda.',
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // --- SECTION 1: National ID ---
                      Text(
                        '1. Identity Verification (NIRA)',
                        style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Enter your 14-character Ugandan National Identification Number (NIN). Must start with CM or CF.',
                        style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                            fontSize: 12),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _ninController,
                        style: AppTextStyles.bodyMedium,
                        maxLength: 14,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'e.g. CM8501234567XY',
                          counterText: '',
                          prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.defaultValue),
                            borderSide: BorderSide(
                                color: AppColors.outlineVariant
                                    .withValues(alpha: 0.3)),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Please enter your NIN';
                          }
                          final reg = RegExp(r'^[C][M|F][A-Z0-9]{12}$');
                          if (!reg.hasMatch(val.toUpperCase())) {
                            return 'Invalid NIN format. Must be 14 chars starting with CM or CF';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // National ID upload
                      _buildUploadTile(
                        isLoading: _isUploadingId,
                        label: _uploadedIdName ?? 'Tap to Upload National ID Card Scan',
                        isUploaded: _uploadedIdName != null,
                        icon: Icons.camera_alt_outlined,
                        onTap: () => _pickDocument(false),
                      ),
                      const SizedBox(height: 24),

                      // --- SECTION 2: ERA Permit ---
                      Text(
                        '2. ERA Installation Permit Certificate',
                        style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 12),

                      // ERA class dropdown
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(AppRadius.defaultValue),
                          border: Border.all(
                              color:
                                  AppColors.outlineVariant.withValues(alpha: 0.3)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedEraClass,
                            isExpanded: true,
                            onChanged: (String? val) {
                              if (val != null) {
                                setState(() {
                                  _selectedEraClass = val;
                                  _uploadedPermitName = null;
                                  _permitFile = null;
                                });
                              }
                            },
                            items: _eraClasses.map((item) {
                              return DropdownMenuItem<String>(
                                value: item['class']!,
                                child: Text(item['label']!,
                                    style: AppTextStyles.bodyMedium),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Class description info box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFEFA),
                          border:
                              Border.all(color: const Color(0xFFFFEFA6)),
                          borderRadius:
                              BorderRadius.circular(AppRadius.defaultValue),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Scope for $_selectedEraClass:',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF785900)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _eraClasses.firstWhere(
                                  (c) => c['class'] == _selectedEraClass)['desc']!,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6C5000),
                                  height: 1.3),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.stars_rounded,
                                    color: Color(0xFFFABD00), size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Profile Badge: ${_eraClasses.firstWhere((c) => c["class"] == _selectedEraClass)["badge"]}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11,
                                      color: Color(0xFF261A00)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ERA permit upload
                      _buildUploadTile(
                        isLoading: _isUploadingPermit,
                        label: _uploadedPermitName ??
                            'Tap to Upload ERA Certificate (PDF/Image)',
                        isUploaded: _uploadedPermitName != null,
                        icon: Icons.upload_file_outlined,
                        onTap: () => _pickDocument(true),
                      ),
                      const SizedBox(height: 24),

                      // Terms & Privacy Acknowledgement
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.shield_outlined, size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'By submitting, you agree to comply with the ',
                                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => const TermsAndConditionsScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Terms & Conditions',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    ', ',
                                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => const PrivacyPolicyScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Privacy Policy',
                                      style: TextStyle(
                                        color: Color(0xFF00875A),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    ', and Electrical Safety Code.',
                                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Submit button
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          child: Text(
                            'Complete Verification',
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildUploadTile({
    required bool isLoading,
    required String label,
    required bool isUploaded,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.defaultValue),
          border: Border.all(
            color: isUploaded
                ? const Color(0xFF4CAF50)
                : AppColors.outlineVariant.withValues(alpha: 0.3),
            width: isUploaded ? 2.0 : 1.0,
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      isUploaded ? Icons.check_circle : icon,
                      color: isUploaded
                          ? const Color(0xFF4CAF50)
                          : AppColors.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: isUploaded
                              ? const Color(0xFF4CAF50)
                              : AppColors.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!isUploaded)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          'Browse',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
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
