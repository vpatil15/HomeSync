import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/app_scope.dart';
import '../../models/store.dart';
import '../../services/location_service.dart';
import '../screens/nearby_stores_screen.dart';

/// A small map on the Shopping List with pins for the grocery stores near
/// the user, the three closest stores underneath, and a button to the full
/// map. Tapping the map also opens the full map.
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

  /// How many stores show under the map before "View all".
  static const _closestCount = 3;

  bool _hasLocationPermission = false;
  bool _loading = true;
  bool _showAllStores = false;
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

  void _openFullMap() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NearbyStoresScreen()),
    );
  }

  /// Moves the small map to [store] and shows its name.
  void _showStore(Store store) {
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(
        LatLng(store.latitude, store.longitude), 16));
    _mapController?.showMarkerInfoWindow(MarkerId(store.placeId));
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
                // Tapping the small map opens the full map; tapping a pin
                // still shows its name.
                onTap: widget.interactive ? null : (_) => _openFullMap(),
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
                    avatar:
                        Icon(Icons.storefront, size: 18, color: scheme.primary),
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
        ),
        if (_stores.isNotEmpty) _closestStores(context),
        Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: _openFullMap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Explore Nearby Stores'),
          ),
        ),
      ],
    );
  }

  /// The closest stores (nearest first), with a button to show them all.
  Widget _closestStores(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown =
        _showAllStores ? _stores : _stores.take(_closestCount).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Closest to you',
            style:
                theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final store in shown)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.storefront_outlined,
                      color: scheme.onPrimaryContainer),
                ),
                title: Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: store.address.isEmpty
                    ? null
                    : Text(store.address,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: store.distanceMeters == null
                    ? null
                    : Text(
                        distanceLabel(store.distanceMeters!),
                        style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.primary, fontWeight: FontWeight.w600),
                      ),
                onTap: () => _showStore(store),
              ),
            ),
          if (_stores.length > _closestCount)
            TextButton.icon(
              onPressed: () => setState(() => _showAllStores = !_showAllStores),
              icon: Icon(_showAllStores
                  ? Icons.keyboard_arrow_up
                  : Icons.keyboard_arrow_down),
              label: Text(_showAllStores
                  ? 'Show less'
                  : 'View all ${_stores.length} stores'),
            ),
        ],
      ),
    );
  }
}
