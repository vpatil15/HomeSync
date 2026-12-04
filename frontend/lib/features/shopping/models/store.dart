class Store {
  final String id;
  final String placeId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  /// How far the store is from where the search was made, in metres.
  /// Only set for search results.
  final int? distanceMeters;

  const Store({
    required this.id,
    required this.placeId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.distanceMeters,
  });

  factory Store.fromMap(
    Map<String, dynamic> map,
    String id,
  ) {
    return Store(
      id: id,
      placeId: map['placeId'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      distanceMeters: (map['distanceMeters'] as num?)?.round(),
    );
  }

  /// A store returned by the nearby store search.
  factory Store.fromSearch(Map<String, dynamic> map) {
    final placeId = map['placeId'] as String? ?? '';
    return Store.fromMap(map, placeId);
  }

  Map<String, dynamic> toMap() {
    return {
      'placeId': placeId,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

/// "350 ft", "0.4 mi" or "3 mi".
String distanceLabel(int meters) {
  final feet = meters * 3.28084;
  if (feet < 1000) return '${(feet / 10).round() * 10} ft';
  final miles = meters / 1609.344;
  if (miles < 10) return '${miles.toStringAsFixed(1)} mi';
  return '${miles.round()} mi';
}
