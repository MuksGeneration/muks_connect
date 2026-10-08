import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../constants/app_theme.dart';
import '../services/auth_provider.dart';
import '../services/data_service.dart';
import '../services/location_service.dart';

class ServiceRequestScreen extends StatefulWidget {
  const ServiceRequestScreen({super.key});

  @override
  State<ServiceRequestScreen> createState() => _ServiceRequestScreenState();
}

class _ServiceRequestScreenState extends State<ServiceRequestScreen> {
  final _formKey = GlobalKey<FormState>();

  String _selectedServiceType = 'Electrical Installation';
  final TextEditingController _descriptionController = TextEditingController();
  
  // Localized Village-level inputs
  final TextEditingController _districtController = TextEditingController(text: 'Kampala');
  final TextEditingController _divisionController = TextEditingController(text: 'Central');
  final TextEditingController _zoneController = TextEditingController(text: 'Nakasero Zone II');
  final TextEditingController _landmarkController = TextEditingController(text: 'Opposite State House Gate');

  // Live Location Pinning state
  bool _isPinningLocation = false;
  LocationResult? _pinnedLocation;

  // Media Attachment Engine state
  final List<String> _attachedMedia = [];
  bool _isAttaching = false;

  // Milestone Payout Structuring state
  String _payoutType = 'single'; // 'single' or 'milestones'
  String _selectedMilestoneSplit = '30% Start / 40% Mid / 30% End';

  DateTime? _selectedDate;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    _districtController.dispose();
    _divisionController.dispose();
    _zoneController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _simulateAttachMedia() async {
    setState(() {
      _isAttaching = true;
    });
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) {
      setState(() {
        _isAttaching = false;
        final count = _attachedMedia.length + 1;
        _attachedMedia.add('electrical_fault_evidence_$count.jpg');
      });
    }
  }

  Future<void> _pinCurrentLocation() async {
    setState(() => _isPinningLocation = true);
    try {
      final loc = await LocationService.getCurrentLocation();
      setState(() {
        _pinnedLocation = loc;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text('📍 Live GPS Pinned: ${loc.formattedCoordinates} (Accuracy ±${loc.accuracyMeters.toStringAsFixed(0)}m)'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade700,
            content: Text('Could not pin GPS: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPinningLocation = false);
      }
    }
  }

  void _submitRequest(String providerName) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    final gpsSuffix = _pinnedLocation != null
        ? ' [GPS: ${_pinnedLocation!.formattedCoordinates}]'
        : '';
    final locationCombined = '${_zoneController.text.trim()}, ${_divisionController.text.trim()}, ${_districtController.text.trim()} (Landmark: ${_landmarkController.text.trim()})$gpsSuffix';

    // Create a new request object
    final newRequest = ServiceRequest(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      serviceType: _selectedServiceType,
      description: _descriptionController.text.trim(),
      date: _selectedDate != null
          ? DateFormat('dd MMM yyyy').format(_selectedDate!)
          : DateFormat('dd MMM yyyy').format(DateTime.now().add(const Duration(days: 1))),
      location: locationCombined,
      providerName: providerName,
      status: 'Pending',
      latitude: _pinnedLocation?.latitude,
      longitude: _pinnedLocation?.longitude,
    );

    // Simulate short delay
    await Future.delayed(const Duration(milliseconds: 1000));

    if (mounted) {
      final providerId = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'john-kato';
      final authProvider = context.read<AuthProvider>();

      // Save in DataService state
      context.read<DataService>().addRequest(
        newRequest,
        providerId: providerId,
        clientId: authProvider.user?.uid,
      );

      setState(() {
        _isSubmitting = false;
      });

      // Show custom dialog or pop directly to Home Dashboard
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
              SizedBox(width: 8),
              Text('Booking Registered'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your request has been successfully submitted to $providerName.',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (_payoutType == 'milestones')
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7E6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFFABD00), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Milestone Escrow: $_selectedMilestoneSplit activated.',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF785900)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close request page
                Navigator.pop(context); // Close profile page (go back to list/home)
              },
              child: const Text(
                'OK',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get providerId from route arguments
    final providerId = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'john-kato';

    final dataService = context.watch<DataService>();
    final provider = dataService.providers.firstWhere(
      (p) => p.id == providerId,
      orElse: () => dataService.providers.first,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
        ),
        title: const Text(
          'Request Service',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.containerPadding),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Service Type Dropdown
              const Text(
                'Service Type',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedServiceType,
                decoration: _buildInputDecoration(),
                items: provider.services.map((service) {
                  return DropdownMenuItem<String>(
                    value: service,
                    child: Text(service, style: AppTextStyles.bodyMedium),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedServiceType = val;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // 2. Description Text Area
              const Text(
                'Fault Description',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                maxLength: 500,
                style: AppTextStyles.bodyMedium,
                decoration: _buildInputDecoration(
                  hintText: 'Describe the issue (e.g. breaker tripping, wires sparking when high load appliance is on)',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please describe the service you need';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),

              // 3. Media Attachment Engine (Low-Data Optimized Compress)
              const Text(
                'Media Attachments (Auto-compressed to save bundles)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _isAttaching ? null : _simulateAttachMedia,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.photo_library_outlined, color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isAttaching ? 'Compressing and attaching...' : 'Add fault photo or short video',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
                        ),
                      ),
                      if (_isAttaching)
                        const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    ],
                  ),
                ),
              ),
              if (_attachedMedia.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _attachedMedia.map((m) {
                    return Chip(
                      label: Text(m, style: const TextStyle(fontSize: 11)),
                      backgroundColor: Colors.blue.shade50,
                      deleteIcon: const Icon(Icons.close, size: 14),
                      onDeleted: () {
                        setState(() {
                          _attachedMedia.remove(m);
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),

              // 4. Preferred Date Picker (Scheduled Maintenance Calendar)
              const Text(
                'Schedule Date & Time',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _selectDate(context),
                child: AbsorbPointer(
                  child: TextFormField(
                    decoration: _buildInputDecoration(
                      hintText: _selectedDate != null
                          ? DateFormat('dd MMM yyyy').format(_selectedDate!)
                          : 'Pick Date (or default is Tomorrow)',
                      suffixIcon: const Icon(
                        Icons.calendar_month_outlined,
                        color: AppColors.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 5. Village-Level Navigation Inputs
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Location Inputs (Uganda Village-Level)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (_pinnedLocation == null)
                    TextButton.icon(
                      onPressed: _isPinningLocation ? null : _pinCurrentLocation,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: _isPinningLocation
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                            )
                          : const Icon(Icons.my_location_rounded, size: 16, color: AppColors.primary),
                      label: Text(
                        _isPinningLocation ? 'Locating...' : 'Pin GPS',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                ],
              ),
              if (_pinnedLocation != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GPS Pinned: ${_pinnedLocation!.formattedCoordinates}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                            Text(
                              'Accuracy ±${_pinnedLocation!.accuracyMeters.toStringAsFixed(0)}m (High Precision)',
                              style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Preview on Google Maps',
                        icon: const Icon(Icons.map_rounded, size: 18, color: AppColors.primary),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          if (_pinnedLocation != null) {
                            LocationService.openInGoogleMaps(
                              _pinnedLocation!.latitude,
                              _pinnedLocation!.longitude,
                              label: 'Service Request Pin',
                            );
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'Re-detect GPS',
                        icon: const Icon(Icons.refresh_rounded, size: 18, color: AppColors.primary),
                        visualDensity: VisualDensity.compact,
                        onPressed: _isPinningLocation ? null : _pinCurrentLocation,
                      ),
                      IconButton(
                        tooltip: 'Clear Pin',
                        icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _pinnedLocation = null),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _districtController,
                      style: AppTextStyles.bodyMedium,
                      decoration: _buildInputDecoration(hintText: 'District'),
                      validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _divisionController,
                      style: AppTextStyles.bodyMedium,
                      decoration: _buildInputDecoration(hintText: 'Division'),
                      validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _zoneController,
                style: AppTextStyles.bodyMedium,
                decoration: _buildInputDecoration(hintText: 'Zone / Village / Cell'),
                validator: (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _landmarkController,
                style: AppTextStyles.bodyMedium,
                maxLines: 2,
                decoration: _buildInputDecoration(
                  hintText: 'Local Landmarks (e.g. Near Bodaboda Stage, opposite yellow shop)',
                  prefixIcon: const Icon(Icons.pin_drop_outlined, size: 20),
                ),
                validator: (val) => val == null || val.isEmpty ? 'Required to assist matching navigation' : null,
              ),
              const SizedBox(height: AppSpacing.lg),

              // 6. Payment Milestone Structuring
              const Text(
                'Milestone Payout Escrow Structuring',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Single 100% Payout'),
                    selected: _payoutType == 'single',
                    selectedColor: AppColors.primaryFixed,
                    onSelected: (val) {
                      setState(() {
                        _payoutType = 'single';
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Milestone Splits'),
                    selected: _payoutType == 'milestones',
                    selectedColor: AppColors.primaryFixed,
                    onSelected: (val) {
                      setState(() {
                        _payoutType = 'milestones';
                      });
                    },
                  ),
                ],
              ),
              if (_payoutType == 'milestones') ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedMilestoneSplit,
                  decoration: _buildInputDecoration(),
                  items: const [
                    DropdownMenuItem(value: '30% Start / 40% Mid / 30% End', child: Text('30% Upfront, 40% Midway, 30% Handover')),
                    DropdownMenuItem(value: '50% Start / 50% End', child: Text('50% Upfront, 50% Handover')),
                    DropdownMenuItem(value: '10% Start / 40% Installation / 50% Certification', child: Text('10% Draft, 40% Wiring, 50% Inspection')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedMilestoneSplit = val;
                      });
                    }
                  },
                ),
              ],
              const SizedBox(height: 32),

              // Send Request Button
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : () => _submitRequest(provider.name),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Submit Request to Escrow',
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({String? hintText, Widget? prefixIcon, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5), width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5), width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        borderSide: const BorderSide(color: AppColors.primary, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        borderSide: const BorderSide(color: AppColors.error, width: 1.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        borderSide: const BorderSide(color: AppColors.error, width: 2.0),
      ),
    );
  }
}
