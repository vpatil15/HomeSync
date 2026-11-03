class Household {
  const Household({
    required this.id,
    required this.name,
    required this.ownerId,
    this.address = const HouseholdAddress(),
  });

  final String id;
  final String name;

  /// The uid of the person who created the household.
  final String ownerId;
  final HouseholdAddress address;

  Household copyWith({String? name, HouseholdAddress? address}) {
    return Household(
      id: id,
      name: name ?? this.name,
      ownerId: ownerId,
      address: address ?? this.address,
    );
  }
}

class HouseholdAddress {
  const HouseholdAddress({
    this.street = '',
    this.unit = '',
    this.city = '',
    this.state = '',
    this.postalCode = '',
  });

  /// House number and street, e.g. "500 El Camino Real".
  final String street;

  /// Apartment, unit or house number inside a building. Optional.
  final String unit;
  final String city;
  final String state;
  final String postalCode;

  bool get isEmpty =>
      street.isEmpty && unit.isEmpty && city.isEmpty && postalCode.isEmpty;

  /// The address on one or two lines, skipping empty parts.
  String get formatted {
    final line1 = [street, if (unit.isNotEmpty) unit].join(', ');
    final line2 = [
      city,
      [state, postalCode].where((part) => part.isNotEmpty).join(' '),
    ].where((part) => part.isNotEmpty).join(', ');
    return [line1, line2].where((line) => line.isNotEmpty).join('\n');
  }
}
