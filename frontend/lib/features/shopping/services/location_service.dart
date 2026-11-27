
import 'package:geolocator/geolocator.dart';

class LocationService {

  /// Gets the user's current location.
  ///
  /// Returns null if location services are disabled
  /// or the user has not granted permission.
  Future<Position?> getCurrentLocation() async {

    // Check whether location services are enabled.
    bool serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return null;
    }

    // Check location permission.
    LocationPermission permission =
        await Geolocator.checkPermission();

    // Request permission if it has not been granted.
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    // Stop if permission is denied.
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    // Retrieve the user's current coordinates.
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }
}
