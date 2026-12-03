import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/app_scope.dart';
import '../../models/store.dart';
import '../../services/location_service.dart';

/// A small map on the Shopping List with pins for the grocery stores near
/// the user. "Explore Nearby Stores" opens the full map.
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

  bool _hasLocationPermission = false;
  bool _loading = true;
  String? _message;
  List<Store> _stores = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final result = await const LocationService().getCurrentLocation();
    if (!mounted) return;
    final position = result.position;
    if (position == null) {
      setState(() {
        _loading = false;
        _message = result.message;
      });
      return;
    }

    final here = LatLng(position.latitude, position.longitude);
    setState(() => _hasLocationPermission = true);
    await _mapController?.animateCamera(CameraUpdate.newLatLngZoom(here, 13));

    try {
      final stores = await AppScope.services(context).storeSearch.searchNearby(
            latitude: here.latitude,
            longitude: here.longitude,
          );
      if (!mounted) return;
      setState(() {
        _stores = stores;
        _loading = false;
        _message = null;
      });
    } on Exception catch (error) {
      debugPrint('Store search failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Could not find stores right now.';
      });
    }
  }

  Set<Marker> get _markers => {
        for (final store in _stores)
          Marker(
            markerId: MarkerId(store.placeId),
            position: LatLng(store.latitude, store.longitude),
            infoWindow: InfoWindow(
              title: store.name,
              snippet: store.distanceMeters == null
                  ? null
                  : distanceLabel(store.distanceMeters!),
            ),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _defaultPosition,
            onMapCreated: (controller) => _mapController = controller,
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
          if (_loading)
            const Positioned(
              top: 12,
              right: 12,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
          if (!_loading && _message == null)
            Positioned(
              top: 10,
              left: 10,
              child: Chip(
                avatar: Icon(Icons.storefront, size: 18, color: scheme.primary),
                label: Text(_stores.isEmpty
                    ? 'No stores nearby'
                    : '${_stores.length} stores nearby'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          if (_message != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(_message!, textAlign: TextAlign.center),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
