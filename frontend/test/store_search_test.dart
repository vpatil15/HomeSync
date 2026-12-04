import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/shopping/data/store_search_service.dart';
import 'package:homesync/features/shopping/models/store.dart';

void main() {
  test('a search result becomes a store', () {
    final store = Store.fromSearch({
      'placeId': 'abc',
      'name': 'Corner Market',
      'address': '1 Main St',
      'latitude': 37.35,
      'longitude': -121.94,
      'distanceMeters': 412.6,
    });
    expect(store.id, 'abc');
    expect(store.placeId, 'abc');
    expect(store.name, 'Corner Market');
    expect(store.latitude, 37.35);
    expect(store.distanceMeters, 413);
  });

  test('saved stores have no distance', () {
    final store = Store.fromMap(
        {'placeId': 'p', 'name': 'Shop', 'latitude': 1, 'longitude': 2}, 'p');
    expect(store.distanceMeters, isNull);
    expect(store.latitude, 1.0);
  });

  test('distances are shown in feet and miles', () {
    expect(distanceLabel(30), '100 ft');
    expect(distanceLabel(250), '820 ft');
    expect(distanceLabel(650), '0.4 mi');
    expect(distanceLabel(4828), '3.0 mi');
    expect(distanceLabel(20000), '12 mi');
  });

  test('without search set up, no stores are found', () async {
    const service = NoStoreSearchService();
    expect(await service.searchNearby(latitude: 0, longitude: 0), isEmpty);
  });
}
