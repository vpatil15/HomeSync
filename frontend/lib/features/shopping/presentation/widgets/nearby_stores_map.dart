
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../screens/google_maps_test_screen.dart';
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

  // Keeps track of the mini map's latest center and zoom.
  CameraPosition _currentCameraPosition = _defaultPosition;

  final GooglePlacesService _placesService = GooglePlacesService();

  bool _hasLocationPermission = false;
  bool _loadingLocation = true;
  bool _loadingStores = false;
  bool _showAllStores = false;

  Position? _userPosition;
  List<Store> _stores = [];

  String? _locationMessage;
  String? _storeMessage;

  List<Store> get _sortedStores {
    if (_userPosition == null) return [];

    final stores = List<Store>.from(_stores);

    stores.sort((a, b) {
      final distanceA = Geolocator.distanceBetween(
        _userPosition!.latitude,
        _userPosition!.longitude,
        a.latitude,
        a.longitude,
      );

      final distanceB = Geolocator.distanceBetween(
        _userPosition!.latitude,
        _userPosition!.longitude,
        b.latitude,
        b.longitude,
      );

      return distanceA.compareTo(distanceB);
    });

    return stores;
  }

  String _formatDistance(Store store) {
    final distance = Geolocator.distanceBetween(
      _userPosition!.latitude,
      _userPosition!.longitude,
      store.latitude,
      store.longitude,
    );

    final miles = distance / 1609.344;

    if (miles < 0.1) {
      return '${(distance * 3.28084).round()} ft away';
    }

    return '${miles.toStringAsFixed(1)} mi away';
  }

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

      final userCameraPosition = CameraPosition(
        target: LatLng(position.latitude, position.longitude),
        zoom: 13,
      );

      _currentCameraPosition = userCameraPosition;

      await _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(userCameraPosition),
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

  // Opens the full map using the mini map's current camera position.
  void _openFullScreenMap() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GoogleMapsTestScreen(
          initialCameraPosition: _currentCameraPosition,
        ),
      ),
    );
  }

  Widget _buildStoreList() {
    final sortedStores = _sortedStores;

    final displayedStores = _showAllStores
        ? sortedStores
        : sortedStores.take(3).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Closest to You',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_stores.length} stores found',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          ...displayedStores.map((store) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.storefront_outlined,
                    color: Theme.of(context)
                        .colorScheme
                        .onPrimaryContainer,
                  ),
                ),
                title: Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 3),
                    Text(
                      store.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatDistance(store),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  final storeCameraPosition = CameraPosition(
                    target: LatLng(
                      store.latitude,
                      store.longitude,
                    ),
                    zoom: 16,
                  );

                  // Update the saved camera position as well as moving the map.
                  _currentCameraPosition = storeCameraPosition;

                  _mapController?.animateCamera(
                    CameraUpdate.newCameraPosition(
                      storeCameraPosition,
                    ),
                  );
                },
              ),
            );
          }),

          if (_stores.length > 3)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _showAllStores = !_showAllStores;
                  });
                },
                icon: Icon(
                  _showAllStores
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                ),
                label: Text(
                  _showAllStores
                      ? 'Show Less'
                      : 'View All ${_stores.length} Stores',
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: _defaultPosition,

                onMapCreated: (controller) {
                  _mapController = controller;

                  if (_userPosition != null) {
                    final userCameraPosition = CameraPosition(
                      target: LatLng(
                        _userPosition!.latitude,
                        _userPosition!.longitude,
                      ),
                      zoom: 13,
                    );

                    _currentCameraPosition = userCameraPosition;

                    controller.animateCamera(
                      CameraUpdate.newCameraPosition(
                        userCameraPosition,
                      ),
                    );
                  }
                },

                // Keep the latest map center and zoom updated.
                onCameraMove: (position) {
                  _currentCameraPosition = position;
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

                // Blank map taps open the full-screen map.
                // Marker taps continue to show their info windows.
                onTap: widget.interactive
                    ? null
                    : (_) => _openFullScreenMap(),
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
        ),

        if (_stores.isNotEmpty) _buildStoreList(),
        Padding(
  padding: const EdgeInsets.all(12),
  child: SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _openFullScreenMap,
      icon: const Icon(Icons.map_outlined),
      label: const Text('Explore Nearby Stores'),
    ),
  ),
),
      ],
    );
  }
}
