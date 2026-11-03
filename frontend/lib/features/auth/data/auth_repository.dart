/// Thrown when sign up or login fails. [message] is safe to show the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Login and account management. FirebaseAuthRepository is the real
/// implementation; tests use an in-memory fake.
abstract class AuthRepository {
  /// Emits the logged-in user's id, or null when logged out.
  Stream<String?> authStateChanges();

  /// Creates an account and returns its user id. The new account is logged in.
  Future<String> signUp({required String email, required String password});

  Future<void> logIn({required String email, required String password});

  Future<void> logOut();

  /// Emails the person a link to choose a new password.
  Future<void> sendPasswordReset(String email);
}
