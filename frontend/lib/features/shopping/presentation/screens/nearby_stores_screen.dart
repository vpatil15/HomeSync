import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/app_scope.dart';
import '../../models/store.dart';
import '../../services/location_service.dart';

/// A full map of the grocery stores near the user, with a list underneath,
/// nearest first. Tapping a store moves the map to it and shows its pin.
class NearbyStoresScreen extends StatefulWidget {
  const NearbyStoresScreen({super.key});

  @override
  State<NearbyStoresScreen> createState() => _NearbyStoresScreenState();
}

class _NearbyStoresScreenState extends State<NearbyStoresScreen> {
  static const _fallback = LatLng(37.7749, -122.4194);

  /// The map has to move this far before "Search this area" appears.
  static const _moveToSearchAgain = 800.0; // metres

  GoogleMapController? _map;
  bool _hasLocation = false;
  String? _locationMessage;

  LatLng _searchCenter = _fallback;
  LatLng _cameraCenter = _fallback;
  bool _showSearchHere = false;

  bool _loading = true;
  String? _error;
  List<Store> _stores = const [];
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _locationMessage = null;
    });
    final result = await const LocationService().getCurrentLocation();
    if (!mounted) return;
    final position = result.position;
    final center = position == null
        ? _cameraCenter
        : LatLng(position.latitude, position.longitude);
    setState(() {
      _hasLocation = position != null;
      _locationMessage = result.message;
    });
    await _map?.moveCamera(CameraUpdate.newLatLngZoom(center, 14));
    await _search(center);
  }

  Future<void> _search(LatLng center) async {
    setState(() {
      _loading = true;
      _error = null;
      _showSearchHere = false;
      _searchCenter = center;
    });
    try {
      final stores = await AppScope.services(context).storeSearch.searchNearby(
            latitude: center.latitude,
            longitude: center.longitude,
          );
      if (!mounted) return;
      setState(() {
        _stores = stores;
        _selectedId = null;
        _loading = false;
      });
      _fitToNearest(center);
    } on Exception catch (error) {
      debugPrint('Store search failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not find stores right now.';
      });
    }
  }

  /// Zooms so the search point and the closest few stores are all visible.
  void _fitToNearest(LatLng center) {
    if (_stores.isEmpty || _map == null) return;
    final points = [
      center,
      for (final s in _stores.take(5)) LatLng(s.latitude, s.longitude),
    ];
    double minLat = points.first.latitude, maxLat = minLat;
    double minLng = points.first.longitude, maxLng = minLng;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    _map!.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      ),
      60,
    ));
  }

  void _select(Store store) {
    setState(() => _selectedId = store.placeId);
    _map?.animateCamera(CameraUpdate.newLatLngZoom(
        LatLng(store.latitude, store.longitude), 16));
    _map?.showMarkerInfoWindow(MarkerId(store.placeId));
  }

  void _cameraIdle() {
    final moved = Geolocator.distanceBetween(
      _searchCenter.latitude,
      _searchCenter.longitude,
      _cameraCenter.latitude,
      _cameraCenter.longitude,
    );
    final show = !_loading && moved > _moveToSearchAgain;
    if (show != _showSearchHere) setState(() => _showSearchHere = show);
  }

  Set<Marker> get _markers => {
        for (final store in _stores)
          Marker(
            markerId: MarkerId(store.placeId),
            position: LatLng(store.latitude, store.longitude),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              store.placeId == _selectedId
                  ? BitmapDescriptor.hueAzure
                  : BitmapDescriptor.hueRed,
            ),
            infoWindow: InfoWindow(
              title: store.name,
              snippet: [
                if (store.distanceMeters != null)
                  distanceLabel(store.distanceMeters!),
                if (store.address.isNotEmpty) store.address,
              ].join(' · '),
            ),
            onTap: () => setState(() => _selectedId = store.placeId),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby stores')),
      body: Column(
        children: [
          if (_locationMessage != null)
            MaterialBanner(
              leading: const Icon(Icons.location_off_outlined),
              content: Text(
                  '$_locationMessage Showing stores around the map instead.'),
              actions: [
                TextButton(onPressed: _start, child: const Text('Try again')),
              ],
            ),
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition:
                      const CameraPosition(target: _fallback, zoom: 13),
                  onMapCreated: (controller) => _map = controller,
                  onCameraMove: (position) => _cameraCenter = position.target,
                  onCameraIdle: _cameraIdle,
                  markers: _markers,
                  myLocationEnabled: _hasLocation,
                  myLocationButtonEnabled: _hasLocation,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),
                if (_loading)
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(),
                  ),
                if (_showSearchHere)
                  Positioned(
                    top: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _search(_cameraCenter),
                        icon: const Icon(Icons.search),
                        label: const Text('Search this area'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: _StoreList(
              stores: _stores,
              loading: _loading,
              error: _error,
              selectedId: _selectedId,
              onRetry: () => _search(_searchCenter),
              onTap: _select,
              theme: theme,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreList extends StatelessWidget {
  const _StoreList({
    required this.stores,
    required this.loading,
    required this.error,
    required this.selectedId,
    required this.onRetry,
    required this.onTap,
    required this.theme,
  });

  final List<Store> stores;
  final bool loading;
  final String? error;
  final String? selectedId;
  final VoidCallback onRetry;
  final ValueChanged<Store> onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final scheme = theme.colorScheme;
    if (error != null) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        text: error!,
        action: OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
      );
    }
    if (loading && stores.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (stores.isEmpty) {
      return const _Message(
        icon: Icons.storefront_outlined,
        text: 'No grocery stores found within 3 miles. '
            'Move the map and tap "Search this area".',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(
            '${stores.length} grocery stores nearby',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: stores.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
            itemBuilder: (context, i) {
              final store = stores[i];
              final selected = store.placeId == selectedId;
              return ListTile(
                selected: selected,
                selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
                leading: CircleAvatar(
                  backgroundColor: scheme.secondaryContainer,
                  child: Icon(Icons.storefront,
                      color: scheme.onSecondaryContainer),
                ),
                title: Text(store.name),
                subtitle: store.address.isEmpty
                    ? null
                    : Text(store.address,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: store.distanceMeters == null
                    ? null
                    : Text(
                        distanceLabel(store.distanceMeters!),
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: scheme.primary),
                      ),
                onTap: () => onTap(store),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant)),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
