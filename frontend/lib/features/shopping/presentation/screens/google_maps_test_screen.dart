
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class GoogleMapsTestScreen extends StatefulWidget {
  const GoogleMapsTestScreen({super.key});

  @override
  State<GoogleMapsTestScreen> createState() =>
      _GoogleMapsTestScreenState();
}

class _GoogleMapsTestScreenState extends State<GoogleMapsTestScreen> {
  GoogleMapController? _mapController;

  static const CameraPosition _fallbackPosition = CameraPosition(
    target: LatLng(37.7749, -122.4194),
    zoom: 13,
  );

  CameraPosition? _initialPosition;
  bool _hasLocationPermission = false;
  bool _loading = true;
  String? _locationMessage;

  @override
  void initState() {
    super.initState();
    _loadCurrentLocation();
  }

  Future<void> _loadCurrentLocation() async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Location services are turned off.');
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission was not granted.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;

      setState(() {
        _hasLocationPermission = true;
        _initialPosition = CameraPosition(
          target: LatLng(
            position.latitude,
            position.longitude,
          ),
          zoom: 15,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _initialPosition = _fallbackPosition;
        _locationMessage =
            'Could not get your location. Showing the default map instead.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Google Maps'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_locationMessage != null)
                  MaterialBanner(
                    content: Text(_locationMessage!),
                    actions: [
                      TextButton(
                        onPressed: _loadCurrentLocation,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                Expanded(
                  child: GoogleMap(
                    initialCameraPosition: _initialPosition!,
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                    zoomControlsEnabled: true,
                    myLocationEnabled: _hasLocationPermission,
                    myLocationButtonEnabled: _hasLocationPermission,
                    compassEnabled: true,
                  ),
                ),
              ],
            ),
    );
  }
}
