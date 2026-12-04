import '../models/store.dart';

/// Finds grocery stores near a point. The app uses Google Places through a
/// Cloud Function; tests use a fake.
abstract class StoreSearchService {
  /// The stores near [latitude], [longitude], nearest first.
  Future<List<Store>> searchNearby({
    required double latitude,
    required double longitude,
  });
}

/// Finds nothing. Used in tests and when search is not set up.
class NoStoreSearchService implements StoreSearchService {
  const NoStoreSearchService();

  @override
  Future<List<Store>> searchNearby({
    required double latitude,
    required double longitude,
  }) async =>
      const [];
}
