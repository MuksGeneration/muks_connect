import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_config.dart';

class SupabaseService {
  SupabaseClient? get client =>
      SupabaseConfig.isConfigured ? Supabase.instance.client : null;

  Future<List<Map<String, dynamic>>> fetchProviders() async {
    final supabase = client;
    if (supabase == null) {
      return const [];
    }

    final response = await supabase
        .from('professional_profiles')
        .select('*, users(full_name, profile_image_url, phone_number, email), professional_services(services(name))');
    return List<Map<String, dynamic>>.from(response as List);
  }

  Future<List<Map<String, dynamic>>> fetchServiceRequests() async {
    final supabase = client;
    if (supabase == null) {
      return const [];
    }

    final response = await supabase
        .from('service_requests')
        .select('*, services(name), professional_profiles(users(full_name))');
    return List<Map<String, dynamic>>.from(response as List);
  }

  Future<void> createServiceRequest({
    required String serviceType,
    required String description,
    required String location,
    required String providerId,
    required String clientId,
    double? latitude,
    double? longitude,
  }) async {
    final supabase = client;
    if (supabase == null) {
      return;
    }

    // Get or create service_id
    String? serviceId;
    try {
      final svcQuery = await supabase
          .from('services')
          .select('id')
          .eq('name', serviceType)
          .maybeSingle();

      if (svcQuery != null) {
        serviceId = svcQuery['id'] as String;
      } else {
        final insertSvc = await supabase
            .from('services')
            .insert({
              'name': serviceType,
              'category': 'general',
            })
            .select('id')
            .single();
        serviceId = insertSvc['id'] as String;
      }
    } catch (e) {
      // In case of conflict or error, try finding again
      final retryQuery = await supabase
          .from('services')
          .select('id')
          .eq('name', serviceType)
          .maybeSingle();
      if (retryQuery != null) {
        serviceId = retryQuery['id'] as String;
      }
    }

    if (serviceId != null) {
      await supabase.from('service_requests').insert({
        'customer_id': clientId,
        'professional_id': providerId,
        'service_id': serviceId,
        'description': description,
        'location': location,
        'status': 'requested',
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      });
    }
  }
}
