import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../models/store.dart';
import 'store_search_service.dart';

/// Calls the `searchNearbyStores` Cloud Function (backend/places), which
/// asks Google Places API (New) for nearby grocery stores. The API key stays
/// on the server, so it is never inside the app.
class FirebaseStoreSearchService implements StoreSearchService {
  FirebaseStoreSearchService({FirebaseFunctions? functions})
      : _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'us-west1');

  final FirebaseFunctions _functions;

  /// Recent results, so the map preview and the full map share one search
  /// and reopening the map nearby doesn't cost another one. Points are
  /// rounded to about 100 m.
  final Map<String, ({DateTime at, List<Store> stores})> _cache = {};
  static const _cacheFor = Duration(minutes: 10);

  @override
  Future<List<Store>> searchNearby({
    required double latitude,
    required double longitude,
  }) async {
    final key =
        '${latitude.toStringAsFixed(3)},${longitude.toStringAsFixed(3)}';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.at) < _cacheFor) {
      return hit.stores;
    }

    final HttpsCallableResult<dynamic> result;
    try {
      result = await _functions.httpsCallable('searchNearbyStores').call({
        'latitude': latitude,
        'longitude': longitude,
      });
    } on FirebaseFunctionsException catch (error) {
      debugPrint('Store search error: ${error.code} ${error.details}');
      rethrow;
    }
    final data = Map<String, dynamic>.from(result.data as Map);
    final raw = (data['stores'] as List?) ?? const [];
    final stores = [
      for (final item in raw)
        Store.fromSearch(Map<String, dynamic>.from(item as Map)),
    ];
    _cache[key] = (at: DateTime.now(), stores: stores);
    return stores;
  }
}
