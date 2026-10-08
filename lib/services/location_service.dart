import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationResult {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String formattedCoordinates;

  const LocationResult({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.formattedCoordinates,
  });
}

class LocationService {
  /// Check whether device location services (GPS) are turned on
  static Future<bool> isServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Check and request location permission from the user
  static Future<LocationPermission> handlePermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission;
  }

  /// Capture the current high-accuracy device GPS coordinates
  static Future<LocationResult> getCurrentLocation() async {
    final serviceEnabled = await isServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceDisabledException();
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permissions are permanently denied. Please enable them in your device settings.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return LocationResult(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      formattedCoordinates: formatCoordinates(position.latitude, position.longitude),
    );
  }

  /// Format latitude and longitude nicely (e.g. 0.3476° N, 32.5825° E)
  static String formatCoordinates(double lat, double lng) {
    final latDir = lat >= 0 ? 'N' : 'S';
    final lngDir = lng >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(4)}° $latDir, ${lng.abs().toStringAsFixed(4)}° $lngDir';
  }

  /// Calculate distance between two coordinates in kilometers
  static double distanceInKm(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    final meters = Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
    return meters / 1000.0;
  }

  /// Open a specific coordinate pin in Google Maps
  static Future<bool> openInGoogleMaps(double lat, double lng, {String? label}) async {
    final googleMapsUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    final geoUrl = Uri.parse('geo:$lat,$lng?q=$lat,$lng${label != null ? '($label)' : ''}');
    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        return await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(geoUrl)) {
        return await launchUrl(geoUrl);
      } else {
        return await launchUrl(googleMapsUrl, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      return false;
    }
  }

  /// Open turn-by-turn navigation or directions in Google Maps
  static Future<bool> openGoogleMapsDirections({
    required double destinationLat,
    required double destinationLng,
    double? originLat,
    double? originLng,
    String? label,
  }) async {
    final buffer = StringBuffer('https://www.google.com/maps/dir/?api=1&destination=$destinationLat,$destinationLng');
    if (originLat != null && originLng != null) {
      buffer.write('&origin=$originLat,$originLng');
    }
    final googleMapsUrl = Uri.parse(buffer.toString());
    final geoUrl = Uri.parse('geo:$destinationLat,$destinationLng?q=$destinationLat,$destinationLng${label != null ? '($label)' : ''}');
    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        return await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(geoUrl)) {
        return await launchUrl(geoUrl);
      } else {
        return await launchUrl(googleMapsUrl, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      return false;
    }
  }
}
