import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/store.dart';
import '../../services/google_places_service.dart';

class GoogleMapsTestScreen extends StatefulWidget {
  final CameraPosition? initialCameraPosition;

  const GoogleMapsTestScreen({
    super.key,
    this.initialCameraPosition,
  });

  @override
  State<GoogleMapsTestScreen> createState() => _GoogleMapsTestScreenState();
}

class _GoogleMapsTestScreenState extends State<GoogleMapsTestScreen> {
  GoogleMapController? _mapController;

  static const CameraPosition _fallbackPosition = CameraPosition(
    target: LatLng(37.7749, -122.4194),
    zoom: 13,
  );

  CameraPosition get _startingPosition =>
      widget.initialCameraPosition ?? _fallbackPosition;

  final GooglePlacesService _placesService = GooglePlacesService();

  CameraPosition? _initialPosition;

  bool _hasLocationPermission = false;
  bool _loading = true;
  bool _loadingStores = false;

  String? _locationMessage;
  String? _storeMessage;

  List<Store> _stores = [];

  Set<Marker> get _markers {
    return _stores.map((store) {
      return Marker(
        markerId: MarkerId(
          store.placeId.isNotEmpty ? store.placeId : store.id,
        ),
        position: LatLng(
          store.latitude,
          store.longitude,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueRed,
        ),
        infoWindow: InfoWindow(
          title: store.name,
          snippet: store.address,
        ),
      );
    }).toSet();
  }

  @override
  void initState() {
    super.initState();
    _loadCurrentLocation();
  }

  Future<void> _loadCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Location services are turned off.');
      }

      LocationPermission permission = await Geolocator.checkPermission();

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
        _initialPosition = _startingPosition;
        _loading = false;
        _loadingStores = true;
        _locationMessage = null;
      });

      await _loadNearbyStores(position);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _initialPosition = _startingPosition;
        _locationMessage =
            'Could not get your location. Showing the default map instead.';
        _loading = false;
      });
    }
  }

  Future<void> _loadNearbyStores(Position position) async {
    try {
      final stores = await _placesService.searchNearbyStores(
        latitude: position.latitude,
        longitude: position.longitude,
        radius: 5000,
      );

      if (!mounted) return;

      setState(() {
        _stores = stores;
        _loadingStores = false;
        _storeMessage =
            stores.isEmpty ? 'No nearby grocery stores found.' : null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingStores = false;
        _storeMessage = 'Could not load nearby stores.';
      });

      debugPrint('Full map store search error: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Grocery Stores'),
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
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: _initialPosition!,
                        onMapCreated: (controller) {
                          _mapController = controller;
                        },
                        markers: _markers,
                        zoomControlsEnabled: true,
                        myLocationEnabled: _hasLocationPermission,
                        myLocationButtonEnabled: _hasLocationPermission,
                        compassEnabled: true,
                        mapToolbarEnabled: false,
                      ),
                      if (_loadingStores)
                        const Positioned(
                          top: 16,
                          right: 16,
                          child: Card(
                            child: Padding(
                              padding: EdgeInsets.all(10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Finding stores...'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_stores.isNotEmpty)
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Text(
                                '${_stores.length} nearby stores',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_storeMessage != null)
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                _storeMessage!,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
