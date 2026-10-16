import '../models/app_user.dart';

/// Thrown when sign up or login fails. [message] is safe to show the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Temporary in-memory account store used until Firebase Authentication is
/// connected. Accounts are lost when the app restarts. Screens only call
/// [signUp], [logIn], and [logOut], so this class is the only thing that needs
/// to change when switching to Firebase.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final Map<String, _Account> _accounts = {};
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;

  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required DateTime dateOfBirth,
    required String password,
  }) async {
    final key = _normalize(email);
    if (_accounts.containsKey(key)) {
      throw const AuthException('An account with this email already exists.');
    }
    _accounts[key] = _Account(
      user: AppUser(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        dateOfBirth: dateOfBirth,
      ),
      password: password,
    );
  }

  Future<AppUser> logIn({
    required String email,
    required String password,
  }) async {
    final account = _accounts[_normalize(email)];
    if (account == null || account.password != password) {
      throw const AuthException('Incorrect email or password.');
    }
    _currentUser = account.user;
    return account.user;
  }

  Future<void> logOut() async {
    _currentUser = null;
  }

  String _normalize(String email) => email.trim().toLowerCase();
}

class _Account {
  const _Account({required this.user, required this.password});

  final AppUser user;
  final String password;
}
