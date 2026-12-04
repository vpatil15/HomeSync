import 'package:geolocator/geolocator.dart';

/// The phone's location, or why it isn't available.
class LocationResult {
  const LocationResult.found(Position this.position) : message = null;
  const LocationResult.unavailable(String this.message) : position = null;

  final Position? position;

  /// A friendly sentence to show when there is no position.
  final String? message;
}

class LocationService {
  const LocationService();

  /// Gets the user's current location, asking for permission if needed.
  Future<LocationResult> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.unavailable(
            'Turn on location services to find stores near you.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.unavailable(
            'Allow location access to find stores near you.');
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.unavailable(
            'Enable location permission in your device settings.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationResult.found(position);
    } on Exception {
      return const LocationResult.unavailable(
          'Could not get your location.');
    }
  }
}
