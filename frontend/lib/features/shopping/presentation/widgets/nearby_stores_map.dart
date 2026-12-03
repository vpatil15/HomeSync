
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/store.dart';
import '../../services/google_places_service.dart';

class NearbyStoresMap extends StatefulWidget {
  final double height;
  final bool interactive;

  const NearbyStoresMap({
    super.key,
    required this.height,
    this.interactive = false,
  });

  @override
  State<NearbyStoresMap> createState() => _NearbyStoresMapState();
}

class _NearbyStoresMapState extends State<NearbyStoresMap> {
  GoogleMapController? _mapController;

  static const CameraPosition _defaultPosition = CameraPosition(
    target: LatLng(37.7749, -122.4194),
    zoom: 12,
  );

  final GooglePlacesService _placesService = GooglePlacesService();

  bool _hasLocationPermission = false;
  bool _loadingLocation = true;
  bool _loadingStores = false;

  Position? _userPosition;
  List<Store> _stores = [];

  String? _locationMessage;
  String? _storeMessage;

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
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _setLocationMessage('Please enable location services.');
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setLocationMessage('Location permission was not granted.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;

      setState(() {
        _userPosition = position;
        _hasLocationPermission = true;
        _loadingLocation = false;
        _loadingStores = true;
        _locationMessage = null;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          13,
        ),
      );

      await _loadNearbyStores(position);
    } catch (error) {
      _setLocationMessage('Could not retrieve your location.');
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
        _storeMessage = stores.isEmpty
            ? 'No nearby grocery stores were found.'
            : null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingStores = false;
        _storeMessage = 'Could not load nearby stores.';
      });

      debugPrint('Nearby store search error: $error');
    }
  }

  void _setLocationMessage(String message) {
    if (!mounted) return;

    setState(() {
      _loadingLocation = false;
      _loadingStores = false;
      _locationMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _defaultPosition,
            onMapCreated: (controller) {
              _mapController = controller;

              if (_userPosition != null) {
                controller.animateCamera(
                  CameraUpdate.newLatLngZoom(
                    LatLng(
                      _userPosition!.latitude,
                      _userPosition!.longitude,
                    ),
                    13,
                  ),
                );
              }
            },
            markers: _markers,
            myLocationEnabled: _hasLocationPermission,
            myLocationButtonEnabled:
                widget.interactive && _hasLocationPermission,
            zoomControlsEnabled: widget.interactive,
            compassEnabled: widget.interactive,
            scrollGesturesEnabled: widget.interactive,
            zoomGesturesEnabled: widget.interactive,
            rotateGesturesEnabled: widget.interactive,
            tiltGesturesEnabled: widget.interactive,
            mapToolbarEnabled: false,
          ),

          if (_loadingLocation || _loadingStores)
            const Positioned(
              top: 12,
              right: 12,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),
            ),

          if (_stores.isNotEmpty)
            Positioned(
              top: 12,
              left: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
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

          if (_locationMessage != null || _storeMessage != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    _locationMessage ?? _storeMessage!,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
