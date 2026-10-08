import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_theme.dart';
import '../constants/backend_config.dart';
import '../constants/marzpay_config.dart';
import '../constants/supabase_config.dart';
import '../services/auth_provider.dart';
import '../services/backend_service.dart';
import '../services/location_service.dart';

class BookingTrackingScreen extends StatefulWidget {
  const BookingTrackingScreen({super.key, this.jobId});

  /// Optional job/service-request id. Also accepted via route arguments
  /// (`/bookings` pushed with an id from my_requests or technician dashboard).
  final String? jobId;

  @override
  State<BookingTrackingScreen> createState() => _BookingTrackingScreenState();
}

class _BookingTrackingScreenState extends State<BookingTrackingScreen> {
  int _currentStep = 1; // 0: Booking Confirmed, 1: En Route, 2: Job Started, 3: Completed

  bool get _useBackend => SupabaseConfig.isConfigured;
  bool _isLoadingJob = false;
  String? _loadError;

  String? _requestId; // service_requests.id
  String? _jobId;
  Map<String, dynamic>? _job;

  // Realtime subscription for live technician location tracking
  StreamSubscription<List<Map<String, dynamic>>>? _jobSubscription;
  bool _isUpdatingClientLocation = false;
  bool _isBroadcastingTechLocation = false;
  double? _customClientLat;
  double? _customClientLng;
  double? _customTechLat;
  double? _customTechLng;
  DateTime? _lastTechGpsUpdate;

  // Review state (customer -> professional; schema supports one direction)
  double _techRating = 5.0;
  bool _reviewsSubmitted = false;
  bool _isSubmittingReview = false;
  bool _hasExistingReview = false;

  // Dispute Arbitration state (local only until admin tooling exists)
  bool _disputed = false;
  String? _uploadedDisputeFile;
  bool _isUploadingDispute = false;

  final List<Map<String, String>> _steps = [
    {
      'title': 'Booking Confirmed',
      'time': '10:15 AM',
      'desc': 'We verified your request and assigned an electrician.',
    },
    {
      'title': 'Electrician En Route',
      'time': '10:30 AM',
      'desc': 'Alex Mercer is traveling to your location in Kampala (ETA 12 mins).',
    },
    {
      'title': 'Work in Progress',
      'time': '--:--',
      'desc': 'The technician will start the electrical installation shortly.',
    },
    {
      'title': 'Completed & Inspected',
      'time': '--:--',
      'desc': 'Digital invoice and inspection checklist will be generated.',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (_useBackend) {
      final arg = widget.jobId ??
          (ModalRoute.of(context)?.settings.arguments as String?);
      if (arg != null) {
        _requestId = arg;
        _loadJob();
      }
    }
  }

  @override
  void dispose() {
    _jobSubscription?.cancel();
    super.dispose();
  }

  /// Resolve the real job behind a service request id (or a direct job id).
  Future<void> _loadJob() async {
    setState(() {
      _isLoadingJob = true;
      _loadError = null;
    });
    try {
      Map<String, dynamic>? job;
      final supabase = Supabase.instance.client;
      if (_requestId != null) {
        final rows = await supabase
            .from('jobs')
            .select('*, service_requests(*)')
            .eq('service_request_id', _requestId!)
            .maybeSingle();
        job = rows == null ? null : Map<String, dynamic>.from(rows);
      } else if (_jobId != null) {
        job = await context.read<JobService>().getJobDetails(jobId: _jobId!);
      }

      if (!mounted) return;
      if (job != null) {
        setState(() {
          _job = job;
          _jobId = job!['id'] as String?;
          _currentStep = switch (job['job_status'] as String?) {
            'accepted' => 1,
            'in_progress' => 2,
            'completed' => 3,
            _ => 0,
          };
          _isLoadingJob = false;
        });
        _checkExistingReview();
        _subscribeToJobRealtime();
      } else {
        // Request not yet accepted by the professional — waiting state.
        setState(() {
          _currentStep = 0;
          _isLoadingJob = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _isLoadingJob = false;
      });
    }
  }

  /// Listen for real-time live location broadcasts on the jobs table
  void _subscribeToJobRealtime() {
    if (!_useBackend || _jobId == null) return;
    _jobSubscription?.cancel();
    try {
      _jobSubscription = Supabase.instance.client
          .from('jobs')
          .stream(primaryKey: ['id'])
          .eq('id', _jobId!)
          .listen((data) {
        if (!mounted || data.isEmpty) return;
        final updatedRow = data.first;
        setState(() {
          if (_job != null) {
            _job!['latitude'] = updatedRow['latitude'];
            _job!['longitude'] = updatedRow['longitude'];
            _job!['job_status'] = updatedRow['job_status'];
            _lastTechGpsUpdate = DateTime.now();
            _currentStep = switch (updatedRow['job_status'] as String?) {
              'accepted' => 1,
              'in_progress' => 2,
              'completed' => 3,
              _ => _currentStep,
            };
          }
        });
      });
    } catch (e) {
      debugPrint('Realtime job subscription error: $e');
    }
  }

  /// User / Client pins or updates their location with live device GPS
  Future<void> _pinOrUpdateClientLocation() async {
    setState(() => _isUpdatingClientLocation = true);
    try {
      final loc = await LocationService.getCurrentLocation();
      if (!mounted) return;

      setState(() {
        _customClientLat = loc.latitude;
        _customClientLng = loc.longitude;
        if (_job != null) {
          final sr = _job!['service_requests'] as Map<String, dynamic>?;
          if (sr != null) {
            sr['latitude'] = loc.latitude;
            sr['longitude'] = loc.longitude;
          }
        }
      });

      final reqId = _requestId ?? (_job?['service_request_id'] as String?);
      if (_useBackend && reqId != null) {
        await context.read<JobService>().updateRequestLocation(
              serviceRequestId: reqId,
              latitude: loc.latitude,
              longitude: loc.longitude,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text(
              '📍 Location pinned! Updated to ${loc.formattedCoordinates} (±${loc.accuracyMeters.toStringAsFixed(0)}m)',
            ),
            action: SnackBarAction(
              label: 'View in Maps',
              textColor: Colors.white,
              onPressed: () => LocationService.openInGoogleMaps(
                loc.latitude,
                loc.longitude,
                label: 'Client Pinned Location',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Could not pin location: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingClientLocation = false);
      }
    }
  }

  /// Service Provider / Technician broadcasts their live GPS location
  Future<void> _broadcastTechnicianLocation() async {
    setState(() => _isBroadcastingTechLocation = true);
    try {
      final loc = await LocationService.getCurrentLocation();
      if (!mounted) return;

      setState(() {
        _customTechLat = loc.latitude;
        _customTechLng = loc.longitude;
        _lastTechGpsUpdate = DateTime.now();
        if (_job != null) {
          _job!['latitude'] = loc.latitude;
          _job!['longitude'] = loc.longitude;
        }
      });

      if (_useBackend && _jobId != null) {
        await context.read<JobService>().updateJobLocation(
              jobId: _jobId!,
              latitude: loc.latitude,
              longitude: loc.longitude,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF2E7D32),
            content: Text(
              '📡 Live GPS broadcasted to customer: ${loc.formattedCoordinates} (±${loc.accuracyMeters.toStringAsFixed(0)}m)',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Could not broadcast location: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBroadcastingTechLocation = false);
      }
    }
  }

  /// Service provider follows location to client via Google Maps
  Future<void> _followClientLocation(
    double clientLat,
    double clientLng,
    double techLat,
    double techLng,
    String label,
  ) async {
    final ok = await LocationService.openGoogleMapsDirections(
      destinationLat: clientLat,
      destinationLng: clientLng,
      originLat: techLat,
      originLng: techLng,
      label: label,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not launch Google Maps navigation')),
      );
    }
  }

  /// User tracks service provider in Google Maps
  Future<void> _trackProviderInGoogleMaps(
    double techLat,
    double techLng,
    double clientLat,
    double clientLng,
  ) async {
    final ok = await LocationService.openGoogleMapsDirections(
      destinationLat: techLat,
      destinationLng: techLng,
      originLat: clientLat,
      originLng: clientLng,
      label: 'Service Provider Live Location',
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not launch Google Maps navigation')),
      );
    }
  }

  Future<void> _checkExistingReview() async {
    if (_jobId == null) return;
    try {
      final has = await context.read<ReviewService>().hasReview(jobId: _jobId!);
      if (mounted) {
        setState(() {
          _hasExistingReview = has;
          _reviewsSubmitted = has;
        });
      }
    } catch (e) {
      // Non-fatal: leave review form enabled
    }
  }

  Future<void> _updateJobStatus(String newStatus) async {
    if (_jobId == null) return;
    try {
      final updated = await context.read<JobService>().updateJobStatus(
            jobId: _jobId!,
            newStatus: newStatus,
          );
      if (!mounted) return;
      setState(() {
        _job = updated;
        _currentStep = switch (newStatus) {
          'accepted' => 1,
          'in_progress' => 2,
          'completed' => 3,
          _ => _currentStep,
        };
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update job: $e')),
      );
    }
  }

  Future<void> _completeJob() async {
    if (_jobId == null) return;
    try {
      await context.read<JobService>().completeJob(jobId: _jobId!);
      if (!mounted) return;
      setState(() => _currentStep = 3);
      _loadJob();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not complete job: $e')),
      );
    }
  }

  Future<void> _submitReview() async {
    final job = _job;
    if (job == null || _jobId == null) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final professionalId = job['professional_id'] as String?;
    if (userId == null || professionalId == null) return;

    setState(() => _isSubmittingReview = true);
    try {
      await context.read<ReviewService>().submitReview(
            jobId: _jobId!,
            customerId: userId,
            professionalId: professionalId,
            rating: _techRating.round(),
            reviewText: null,
          );
      if (!mounted) return;
      setState(() {
        _reviewsSubmitted = true;
        _isSubmittingReview = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review submitted. Thank you!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingReview = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit review: $e')),
      );
    }
  }

  /// Live payment path — only when both Supabase and MarzPay are configured.
  /// Mirrors payments_screen's gating so mock mode keeps the simulation flow.
  bool get _paymentsLive => SupabaseConfig.isConfigured && MarzPayConfig.isConfigured;

  Future<void> _payForJob() async {
    final job = _job;
    if (!_paymentsLive || job == null) return;
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) throw Exception('Not signed in');
      final result = await context.read<PaymentService>().createPaymentIntent(
            jobId: job['id'] as String,
            customerId: userId,
          );
      final checkoutUrl = result['checkout_url'] as String?;
      if (checkoutUrl == null) throw Exception('No checkout URL returned');
      final uri = Uri.parse(checkoutUrl);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not open checkout');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start payment: $e')),
      );
    }
  }

  void _submitDispute(String description) {
    setState(() {
      _disputed = true;
    });
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.gavel_rounded, color: AppColors.error, size: 26),
            SizedBox(width: 8),
            Text('Dispute Arbitration Active'),
          ],
        ),
        content: Text(
          'Your dispute has been logged with code ARB-${DateTime.now().millisecond}.\n\nEscrow payouts are locked. Administrator will review the uploaded evidence ($description) and $_uploadedDisputeFile, arbitrating in 24 hours.',
          style: const TextStyle(fontSize: 13, height: 1.3),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showDisputeSheet() {
    final descController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Dispute Arbitration Center', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    'If the installation failed wiring standards or has unresolved safety hazards, you can submit evidence to the platform administrators.',
                    style: TextStyle(fontSize: 11, color: Colors.grey, height: 1.3),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Describe the issue (e.g. breaker sparking, incomplete wiring)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      setModalState(() {
                        _isUploadingDispute = true;
                      });
                      await Future.delayed(const Duration(milliseconds: 850));
                      setModalState(() {
                        _isUploadingDispute = false;
                        _uploadedDisputeFile = 'failed_breaker_wiring.jpg';
                      });
                    },
                    child: Container(
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _uploadedDisputeFile != null ? const Color(0xFF4CAF50) : Colors.grey.shade300,
                        ),
                      ),
                      child: _isUploadingDispute
                          ? const Center(child: CircularProgressIndicator())
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _uploadedDisputeFile != null ? Icons.check_circle : Icons.camera_alt_outlined,
                                  color: _uploadedDisputeFile != null ? const Color(0xFF4CAF50) : AppColors.primary,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  _uploadedDisputeFile ?? 'Upload Fault Evidence Photo',
                                  style: TextStyle(
                                    color: _uploadedDisputeFile != null ? const Color(0xFF4CAF50) : Colors.grey.shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _uploadedDisputeFile == null
                          ? null
                          : () {
                              Navigator.pop(ctx);
                              _submitDispute(descController.text);
                            },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                      child: const Text('SUBMIT DISPUTE TO ARBITRATION', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSummary = _currentStep == 3;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Track Service Request',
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
            if (_isLoadingJob)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (_loadError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.lg),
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
                          'Could not load job data: $_loadError',
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onErrorContainer, fontSize: 12),
                        ),
                      ),
                      TextButton(onPressed: _loadJob, child: const Text('Retry')),
                    ],
                  ),
                ),

            // Status Header Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: showSummary
                    ? const Color(0xFFE8F5E9)
                    : AppColors.primaryFixed.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppRadius.defaultValue),
              ),
              child: Row(
                children: [
                  Icon(
                    showSummary ? Icons.check_circle : Icons.bolt,
                    color: showSummary ? const Color(0xFF4CAF50) : AppColors.primary,
                    size: 28,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          showSummary
                              ? 'Job Status: Completed & Inspected'
                              : _currentStep == 0
                                  ? 'Job Status: Awaiting Confirmation'
                                  : _currentStep == 2
                                      ? 'Job Status: Work in Progress'
                                      : 'Job Status: En Route',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: showSummary ? const Color(0xFF2E7D32) : AppColors.onPrimaryFixedVariant,
                          ),
                        ),
                        Text(
                          showSummary
                              ? (_job?['payment_status'] == 'paid'
                                  ? 'Payment confirmed'
                                  : 'Escrow payout pending payment')
                              : _currentStep == 0
                                  ? 'The professional is reviewing your request'
                                  : _currentStep == 2
                                      ? 'The technician is on site working'
                                      : 'Estimated arrival in 12 minutes',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: showSummary
                                ? const Color(0xFF2E7D32).withValues(alpha: 0.8)
                                : AppColors.onPrimaryFixedVariant.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Live Interactive Location Map
            if (!showSummary) ...[
              Builder(
                builder: (context) {
                  final sr = _job?['service_requests'] as Map<String, dynamic>?;
                  final double clientLat = (sr?['latitude'] as num?)?.toDouble() ?? _customClientLat ?? 0.3476;
                  final double clientLng = (sr?['longitude'] as num?)?.toDouble() ?? _customClientLng ?? 32.5825;
                  final bool hasClientGpsPin = (sr?['latitude'] != null && sr?['longitude'] != null) ||
                      (_customClientLat != null && _customClientLng != null);

                  final double? dbTechLat = (_job?['latitude'] as num?)?.toDouble() ?? _customTechLat;
                  final double? dbTechLng = (_job?['longitude'] as num?)?.toDouble() ?? _customTechLng;
                  final bool hasRealTechGps = dbTechLat != null && dbTechLng != null;

                  final double techLat = hasRealTechGps ? dbTechLat : (clientLat + 0.0118);
                  final double techLng = hasRealTechGps ? dbTechLng : (clientLng - 0.0084);

                  final double distanceKm = LocationService.distanceInKm(techLat, techLng, clientLat, clientLng);
                  final String clientCoordStr = LocationService.formatCoordinates(clientLat, clientLng);
                  final String techCoordStr = LocationService.formatCoordinates(techLat, techLng);
                  final int etaMins = (distanceKm * 3.5).round().clamp(3, 45);

                  final currentUserRole = context.watch<AuthProvider>().user?.role ?? 'client';
                  final bool isTechnician = currentUserRole == 'technician';

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Client Pinned Location Bar
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          color: AppColors.surfaceContainerLow,
                          child: Row(
                            children: [
                              Icon(
                                hasClientGpsPin ? Icons.gps_fixed_rounded : Icons.location_on_rounded,
                                size: 16,
                                color: hasClientGpsPin ? AppColors.primary : AppColors.secondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hasClientGpsPin ? 'User Pinned Site: $clientCoordStr' : 'Service Location: $clientCoordStr',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      hasClientGpsPin ? 'Customer GPS verified' : 'Approximate location pin',
                                      style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: hasClientGpsPin
                                      ? AppColors.primary.withValues(alpha: 0.12)
                                      : Colors.amber.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  hasClientGpsPin ? 'PINNED GPS' : 'APPROX',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: hasClientGpsPin ? AppColors.primary : Colors.amber.shade900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Pin / Update My Location button
                              IconButton(
                                tooltip: 'Pin / Update My GPS',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                icon: _isUpdatingClientLocation
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                      )
                                    : const Icon(Icons.my_location_rounded, size: 18, color: AppColors.primary),
                                onPressed: _isUpdatingClientLocation ? null : _pinOrUpdateClientLocation,
                              ),
                            ],
                          ),
                        ),

                        // 2. Service Provider Live Tracking Status Bar
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: hasRealTechGps
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFF5F5F5),
                            border: Border(
                              top: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.2)),
                              bottom: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.2)),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.directions_car_filled_rounded,
                                size: 16,
                                color: hasRealTechGps ? const Color(0xFF2E7D32) : Colors.blueGrey,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hasRealTechGps
                                          ? 'Technician GPS: $techCoordStr'
                                          : 'Technician En Route (Live Tracking Active)',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: hasRealTechGps ? const Color(0xFF1B5E20) : Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      hasRealTechGps
                                          ? (_lastTechGpsUpdate != null
                                              ? 'Broadcast at ${DateFormat('hh:mm:ss a').format(_lastTechGpsUpdate!)}'
                                              : 'Real-time broadcast from technician device')
                                          : 'Awaiting next GPS broadcast',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: hasRealTechGps ? const Color(0xFF2E7D32) : Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: hasRealTechGps
                                      ? const Color(0xFF2E7D32).withValues(alpha: 0.15)
                                      : Colors.grey.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  hasRealTechGps ? 'LIVE TRACK' : 'EN ROUTE',
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: hasRealTechGps ? const Color(0xFF1B5E20) : Colors.grey.shade700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              // Technician can broadcast their live GPS location
                              if (isTechnician)
                                TextButton.icon(
                                  onPressed: _isBroadcastingTechLocation ? null : _broadcastTechnicianLocation,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: _isBroadcastingTechLocation
                                      ? const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2E7D32)),
                                        )
                                      : const Icon(Icons.satellite_alt_rounded, size: 14, color: Color(0xFF2E7D32)),
                                  label: Text(
                                    _isBroadcastingTechLocation ? 'Sharing...' : 'Share GPS',
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: 'Refresh Technician GPS',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                  icon: const Icon(Icons.refresh_rounded, size: 16, color: AppColors.primary),
                                  onPressed: _loadJob,
                                ),
                            ],
                          ),
                        ),

                        // 3. Map Simulation Canvas
                        SizedBox(
                          height: 180,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Map Grid Background Pattern
                              CustomPaint(
                                painter: _MapGridPainter(),
                              ),

                              // Route line between technician and client
                              CustomPaint(
                                painter: _RoutePathPainter(),
                              ),

                              // Distance Pill badge in center
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.route_rounded, size: 12, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${distanceKm.toStringAsFixed(1)} km • ETA ~$etaMins mins',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Service Provider en route marker
                              Positioned(
                                top: 28,
                                left: 40,
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: hasRealTechGps ? const Color(0xFF2E7D32) : AppColors.primary,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: (hasRealTechGps ? const Color(0xFF2E7D32) : AppColors.primary).withValues(alpha: 0.4),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.directions_car_filled_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                                      ),
                                      child: Text(
                                        hasRealTechGps ? 'Tech (Live GPS)' : 'Electrician En Route',
                                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Pinned Client marker
                              Positioned(
                                bottom: 20,
                                right: 40,
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondary,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.secondary.withValues(alpha: 0.4),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.home_work_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                                      ),
                                      child: Text(
                                        hasClientGpsPin ? 'User Pinned Site' : 'Job Site Pin',
                                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 4. Action Bar: Follow Location & Track Provider in Google Maps
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border(top: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3))),
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.near_me_rounded, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${distanceKm.toStringAsFixed(1)} km away • ETA ~$etaMins mins',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // User Pin button
                                  OutlinedButton.icon(
                                    onPressed: _isUpdatingClientLocation ? null : _pinOrUpdateClientLocation,
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    icon: _isUpdatingClientLocation
                                        ? const SizedBox(
                                            width: 12,
                                            height: 12,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.pin_drop_rounded, size: 14),
                                    label: Text(
                                      hasClientGpsPin ? 'Re-Pin Site' : 'Pin Site GPS',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Follow Location (Technician) OR Track Provider (User) in Google Maps
                                  if (isTechnician)
                                    ElevatedButton.icon(
                                      onPressed: () => _followClientLocation(
                                        clientLat,
                                        clientLng,
                                        techLat,
                                        techLng,
                                        'Client Site: $clientCoordStr',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        visualDensity: VisualDensity.compact,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      icon: const Icon(Icons.navigation_rounded, size: 16),
                                      label: const Text(
                                        'Follow Client (Google Maps)',
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    )
                                  else
                                    ElevatedButton.icon(
                                      onPressed: () => _trackProviderInGoogleMaps(
                                        techLat,
                                        techLng,
                                        clientLat,
                                        clientLng,
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        visualDensity: VisualDensity.compact,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      icon: const Icon(Icons.navigation_rounded, size: 16),
                                      label: const Text(
                                        'Track in Google Maps',
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
            ],

            // Stepper progress timeline (only show when not completed)
            if (!showSummary) ...[
              Text(
                'Tracking Timeline',
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _steps.length,
                itemBuilder: (context, index) {
                  final isCompleted = index < _currentStep;
                  final isActive = index == _currentStep;
                  final step = _steps[index];
 
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isCompleted
                                  ? AppColors.primary
                                  : isActive
                                      ? AppColors.primaryFixed
                                      : Colors.white,
                              border: Border.all(
                                color: isCompleted || isActive ? AppColors.primary : AppColors.outlineVariant,
                                width: 2.0,
                              ),
                            ),
                            child: isCompleted
                                ? const Icon(Icons.check, size: 14, color: Colors.white)
                                : isActive
                                    ? const Center(
                                        child: SizedBox(
                                          width: 8,
                                          height: 8,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                          ),
                                        ),
                                      )
                                    : null,
                          ),
                          if (index < _steps.length - 1)
                            Container(
                              width: 2.0,
                              height: 60.0,
                              color: isCompleted ? AppColors.primary : AppColors.outlineVariant,
                            ),
                        ],
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 2.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    step['title']!,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isActive
                                          ? AppColors.primary
                                          : isCompleted
                                              ? AppColors.onSurface
                                              : AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    step['time']!,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                step['desc']!,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 12.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
            ],

            // If Job is completed (Step 3), display Review & Payout loops
            if (showSummary) ...[
              // 1. Commission Deductions Ledger Card
              Builder(builder: (context) {
                final gross = (( _job?['amount_ugx'] as num?)?.toDouble());
                final hasRealAmount = gross != null && gross > 0;
                final amountText = hasRealAmount
                    ? 'UGX ${NumberFormat('#,###').format(gross.toInt())}'
                    : 'UGX 150,000';
                final commission = hasRealAmount
                    ? BackendConfig.calculatePlatformCommission(gross)
                    : BackendConfig.calculatePlatformCommission(150000);
                final net = hasRealAmount
                    ? BackendConfig.calculateProfessionalEarning(gross)
                    : BackendConfig.calculateProfessionalEarning(150000);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Commission & Escrow Ledger Receipt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        children: [
                          _buildLedgerRow('Gross Contract Payout (Released from Escrow)', amountText),
                          _buildLedgerRow(
                            'Platform Matching Service commission (${(BackendConfig.platformCommissionRate * 100).toStringAsFixed(0)}%)',
                            '- UGX ${NumberFormat('#,###').format(commission.toInt())}',
                            isRed: true,
                          ),
                          const Divider(),
                          _buildLedgerRow('Net Professional Disbursement', 'UGX ${NumberFormat('#,###').format(net.toInt())}', isBold: true),
                        ],
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 20),

              // Customer pays for the completed job (live path only)
              if (_useBackend && _job != null && _job!['payment_status'] != 'paid') ...[
                ElevatedButton.icon(
                  onPressed: _paymentsLive ? _payForJob : null,
                  icon: const Icon(Icons.payment_rounded),
                  label: Text(_paymentsLive ? 'PAY NOW VIA MARZPAY' : 'PAYMENT UNAVAILABLE (CONFIG MISSING)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 2. Review card (customer rates professional — one direction,
              // matches reviews schema: one review per job)
              const Text('Rate your professional', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: (_reviewsSubmitted || _hasExistingReview)
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.green.shade700),
                          const SizedBox(width: 8),
                          Text(
                            _hasExistingReview && !_reviewsSubmitted
                                ? 'You already reviewed this job.'
                                : 'Review submitted. Thank you!',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.green.shade700),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _job == null
                                ? 'Client review for Alex Mercer'
                                : 'How was your experience?',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Row(
                            children: List.generate(5, (index) {
                              final current = index + 1;
                              return IconButton(
                                onPressed: () => setState(() => _techRating = current.toDouble()),
                                icon: Icon(
                                  _techRating >= current ? Icons.star_rounded : Icons.star_outline_rounded,
                                  color: const Color(0xFFFABD00),
                                  size: 28,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _isSubmittingReview
                                ? null
                                : () {
                                    if (_useBackend && _jobId != null) {
                                      _submitReview();
                                    } else {
                                      setState(() => _reviewsSubmitted = true);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Rating saved.'), backgroundColor: Colors.green),
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                            child: _isSubmittingReview
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('SUBMIT RATING', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 20),

              // 3. Dispute Arbitration Portal (local until admin tooling exists)
              if (!_reviewsSubmitted) ...[
                ElevatedButton.icon(
                  onPressed: _disputed ? null : _showDisputeSheet,
                  icon: const Icon(Icons.gavel_rounded),
                  label: Text(_disputed ? 'Arbitration Pending...' : 'RAISE DISPUTE ARBITRATION CASE'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _disputed ? Colors.grey.shade400 : AppColors.error,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Professional-side completion actions
              if (_useBackend &&
                  _jobId != null &&
                  context.watch<AuthProvider>().user?.role == 'technician') ...[
                if ((_job?['job_status'] ?? '') == 'accepted')
                  ElevatedButton.icon(
                    onPressed: () => _updateJobStatus('in_progress'),
                    icon: const Icon(Icons.construction_rounded),
                    label: const Text('START WORK'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondaryContainer,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                if ((_job?['job_status'] ?? '') != 'completed')
                  ElevatedButton.icon(
                    onPressed: _completeJob,
                    icon: const Icon(Icons.task_alt_rounded),
                    label: const Text('MARK JOB COMPLETED'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ],

            // Technician Details Card (only when not completed)
            if (!showSummary) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadius.defaultValue),
                  border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundImage: AssetImage(
                        'assets/images/avatar_alex.png',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Alex Mercer',
                            style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Master Electrician • License #E4590',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 10.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Connecting secure masked call...')),
                        );
                      },
                      icon: const Icon(Icons.phone, color: AppColors.primary),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ],
        ],
      ),
    ),
  );
}

  Widget _buildLedgerRow(String label, String value, {bool isBold = false, bool isRed = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isRed
                  ? Colors.red
                  : isBold
                      ? AppColors.primary
                      : Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Soft map terrain background
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Grid road lines
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0;

    final minorRoadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 3.0;

    // Main horizontal & vertical roads
    canvas.drawLine(Offset(0, size.height * 0.35), Offset(size.width, size.height * 0.35), roadPaint);
    canvas.drawLine(Offset(0, size.height * 0.75), Offset(size.width, size.height * 0.75), roadPaint);
    canvas.drawLine(Offset(size.width * 0.28, 0), Offset(size.width * 0.28, size.height), roadPaint);
    canvas.drawLine(Offset(size.width * 0.72, 0), Offset(size.width * 0.72, size.height), roadPaint);

    // Diagonal arterial road
    canvas.drawLine(Offset(0, size.height * 0.15), Offset(size.width, size.height * 0.85), minorRoadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoutePathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final routePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.65)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final startX = 84.0;
    final startY = 62.0;
    final endX = size.width - 84.0;
    final endY = size.height - 48.0;

    path.moveTo(startX, startY);
    path.lineTo(size.width * 0.28, startY);
    path.lineTo(size.width * 0.28, size.height * 0.75);
    path.lineTo(endX, size.height * 0.75);
    path.lineTo(endX, endY);

    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
