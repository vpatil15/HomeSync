class AppUser {
  const AppUser({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.dateOfBirth,
  });

  final String firstName;
  final String lastName;
  final String email;
  final DateTime dateOfBirth;

  String get fullName => '$firstName $lastName';
}
