import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_config.dart';
import 'supabase_service.dart';

class ElectricalProvider {
  final String id;
  final String name;
  final String specialty;
  final double rating;
  final int reviewsCount;
  final String location;
  final String experience;
  final String jobsDone;
  final String biography;
  final List<String> services;
  final String avatarAsset;

  ElectricalProvider({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.reviewsCount,
    required this.location,
    required this.experience,
    required this.jobsDone,
    required this.biography,
    required this.services,
    required this.avatarAsset,
  });
}

class ServiceRequest {
  final String id;
  final String serviceType;
  final String description;
  final String date;
  final String location;
  final String providerName;
  double? latitude;
  double? longitude;
  String status; // 'Pending', 'Accepted', 'Completed', 'Cancelled'

  ServiceRequest({
    required this.id,
    required this.serviceType,
    required this.description,
    required this.date,
    required this.location,
    required this.providerName,
    required this.status,
    this.latitude,
    this.longitude,
  });
}

class DataService extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();

  final List<ElectricalProvider> _providers = [
    ElectricalProvider(
      id: 'joseph-kato',
      name: 'joseph Kato',
      specialty: 'Electrician',
      rating: 4.8,
      reviewsCount: 120,
      location: 'Kampala',
      experience: '5+ Years',
      jobsDone: '100+',
      biography: 'Professional electrician with over 5 years experience in installation, maintenance and repair of electrical systems. Dedicated to safety, efficiency, and compliance with national wiring regulations.',
      services: [
        'Electrical Installation',
        'Wiring & Rewiring',
        'Fault Finding & Repair',
        'Automotive Electrical',
      ],
      avatarAsset: 'assets/images/avatar_john.png',
    ),
    ElectricalProvider(
      id: 'Julian-Electrician',
      name: 'Julian Electrician',
      specialty: 'Electrician',
      rating: 4.6,
      reviewsCount: 85,
      location: 'Mukono',
      experience: '3+ Years',
      jobsDone: '50+',
      biography: 'Specialized in domestic light installation and building wire diagnostics. Known for responsive and prompt emergency call-outs in Mukono district.',
      services: [
        'Wiring & Rewiring',
        'Fault Finding & Repair',
        'Emergency Repair',
      ],
      avatarAsset: 'assets/images/avatar_alex.png',
    ),
    ElectricalProvider(
      id: 'michael-okello',
      name: 'Michael Okello',
      specialty: 'Electrician',
      rating: 4.7,
      reviewsCount: 64,
      location: 'Entebbe',
      experience: '4+ Years',
      jobsDone: '70+',
      biography: 'Expert technician focused on commercial installations, socket repairs, security systems, and energy auditing.',
      services: [
        'Electrical Installation',
        'Commercial Wiring',
        'Fault Finding & Repair',
      ],
      avatarAsset: 'assets/images/avatar_james.png',
    ),
    ElectricalProvider(
      id: 'david-mukula',
      name: 'David Mukula',
      specialty: 'Electrician',
      rating: 4.5,
      reviewsCount: 40,
      location: 'Busia',
      experience: '2+ Years',
      jobsDone: '30+',
      biography: 'Young and enthusiastic electrician dedicated to residential socket replacement, light installations, and smart device setup.',
      services: [
        'Electrical Installation',
        'Fault Finding & Repair',
      ],
      avatarAsset: 'assets/images/avatar_david.png',
    ),
    ElectricalProvider(
      id: 'Zart-Electrical',
      name: 'Zart Electrical',
      specialty: 'Electrical Engineer',
      rating: 4.9,
      reviewsCount: 98,
      location: 'Wakiso',
      experience: '8+ Years',
      jobsDone: '150+',
      biography: 'Certified Electrical Engineer specializing in high-voltage industrial setups, solar systems, power grid design, and system certifications.',
      services: [
        'Industrial Installation',
        'Solar System Setup',
        'Power Grid Inspections',
      ],
      avatarAsset: 'assets/images/avatar_sarah.png',
    ),
  ];

  final List<ServiceRequest> _requests = [
    ServiceRequest(
      id: 'req-1',
      serviceType: 'Electrical Installation',
      description: 'I need installation of new wiring in my 3 bedroom house.',
      date: '12 May 2024',
      location: 'Kampala, Uganda',
      providerName: 'Joseph Kato',
      status: 'Pending',
    ),
    ServiceRequest(
      id: 'req-2',
      serviceType: 'House Wiring',
      description: 'Wiring upgrade for living room and kitchen outlets.',
      date: '10 May 2024',
      location: 'Mukono, Uganda',
      providerName: 'Julian Electrician',
      status: 'Accepted',
    ),
    ServiceRequest(
      id: 'req-3',
      serviceType: 'Fault Repair',
      description: 'Sparking main distribution board breaker inspection.',
      date: '08 May 2024',
      location: 'Entebbe, Uganda',
      providerName: 'Bahati Deogratias',
      status: 'Completed',
    ),
    ServiceRequest(
      id: 'req-4',
      serviceType: 'Panel Upgrade',
      description: 'Upgrade standard service panel to 200 amps.',
      date: '05 May 2024',
      location: 'Wakiso, Uganda',
      providerName: 'David Mukula',
      status: 'Cancelled',
    ),
  ];

  List<ElectricalProvider> get providers => _providers;
  List<ServiceRequest> get requests => _requests;

  Future<void> fetchRealData() async {
    if (!SupabaseConfig.isConfigured) return;

    try {
      final dbProviders = await _supabaseService.fetchProviders();
      final dbRequests = await _supabaseService.fetchServiceRequests();

      if (dbProviders.isNotEmpty) {
        _providers.clear();
        for (final row in dbProviders) {
          final users = row['users'] as Map?;
          if (users == null) continue;

          final rawServices = row['professional_services'] as List?;
          final servicesList = rawServices
              ?.map((ps) => (ps['services'] as Map?)?['name']?.toString())
              .whereType<String>()
              .toList() ?? [];

          final cat = row['professional_category']?.toString() ?? 'technician';
          final specialty = cat[0].toUpperCase() + cat.substring(1);

          _providers.add(
            ElectricalProvider(
              id: row['id'] as String,
              name: users['full_name']?.toString() ?? 'Professional',
              specialty: specialty,
              rating: double.tryParse(row['average_rating']?.toString() ?? '0.0') ?? 0.0,
              reviewsCount: row['total_reviews'] as int? ?? 0,
              location: (row['service_area'] as List?)?.first?.toString() ?? 'Kampala',
              experience: '${row['years_of_experience'] ?? 0}+ Years',
              jobsDone: '${row['total_reviews'] ?? 0}+',
              biography: row['bio']?.toString() ?? '',
              services: servicesList.isNotEmpty ? servicesList : ['General Electrical'],
              avatarAsset: users['profile_image_url']?.toString() ?? 'assets/images/avatar_john.png',
            ),
          );
        }
      }

      if (dbRequests.isNotEmpty) {
        _requests.clear();
        for (final row in dbRequests) {
          final services = row['services'] as Map?;
          final prof = row['professional_profiles'] as Map?;
          final users = prof?['users'] as Map?;

          final statusRaw = row['status']?.toString() ?? 'requested';
          String status = 'Pending';
          if (statusRaw == 'accepted' || statusRaw == 'in_progress') {
            status = 'Accepted';
          } else if (statusRaw == 'completed') {
            status = 'Completed';
          } else if (statusRaw == 'cancelled' || statusRaw == 'rejected') {
            status = 'Cancelled';
          }

          final requestedAt = row['requested_at']?.toString() ?? '';
          final dateStr = requestedAt.isNotEmpty
              ? DateFormat('dd MMM yyyy').format(DateTime.parse(requestedAt))
              : DateFormat('dd MMM yyyy').format(DateTime.now());

          _requests.add(
            ServiceRequest(
              id: row['id'] as String,
              serviceType: services?['name']?.toString() ?? 'General Services',
              description: row['description']?.toString() ?? '',
              date: dateStr,
              location: row['location']?.toString() ?? '',
              providerName: users?['full_name']?.toString() ?? 'Assigned Professional',
              status: status,
            ),
          );
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching real data from Supabase: $e');
    }
  }

  List<ServiceRequest> getRequestsByStatus(String filter) {
    if (filter == 'All') {
      return _requests;
    }
    return _requests.where((r) => r.status == filter).toList();
  }

  Future<void> addRequest(ServiceRequest request, {String? providerId, String? clientId}) async {
    _requests.insert(0, request);
    notifyListeners();

    if (SupabaseConfig.isConfigured && providerId != null && clientId != null) {
      try {
        await _supabaseService.createServiceRequest(
          serviceType: request.serviceType,
          description: request.description,
          location: request.location,
          providerId: providerId,
          clientId: clientId,
          latitude: request.latitude,
          longitude: request.longitude,
        );
        await fetchRealData();
      } catch (e) {
        debugPrint('Error saving request to Supabase: $e');
      }
    }
  }

  Future<void> updateRequestStatus(String id, String status) async {
    final index = _requests.indexWhere((r) => r.id == id);
    if (index != -1) {
      _requests[index].status = status;
      notifyListeners();
    }

    if (SupabaseConfig.isConfigured) {
      try {
        String dbStatus = 'requested';
        if (status == 'Pending') dbStatus = 'requested';
        if (status == 'Accepted') dbStatus = 'accepted';
        if (status == 'Completed') dbStatus = 'completed';
        if (status == 'Cancelled') dbStatus = 'cancelled';

        final client = Supabase.instance.client;
        await client
            .from('service_requests')
            .update({'status': dbStatus, 'updated_at': DateTime.now().toIso8601String()})
            .eq('id', id);

        await fetchRealData();
      } catch (e) {
        debugPrint('Error updating request status in Supabase: $e');
      }
    }
  }

  Future<void> updateRequestLocation(String id, double latitude, double longitude) async {
    final index = _requests.indexWhere((r) => r.id == id);
    if (index != -1) {
      _requests[index].latitude = latitude;
      _requests[index].longitude = longitude;
      notifyListeners();
    }

    if (SupabaseConfig.isConfigured) {
      try {
        final client = Supabase.instance.client;
        await client
            .from('service_requests')
            .update({
              'latitude': latitude,
              'longitude': longitude,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', id);

        await fetchRealData();
      } catch (e) {
        debugPrint('Error updating request location in Supabase: $e');
      }
    }
  }
}
