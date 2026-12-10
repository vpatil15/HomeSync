/// Thrown when sign up or login fails. [message] is safe to show the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Thrown by [AuthRepository.changePassword] when the person logged in a
/// while ago: Firebase wants their current password before changing it.
class RecentLoginRequired implements Exception {
  const RecentLoginRequired();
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

  /// Sets a new password for the logged-in person. If [currentPassword] is
  /// given, it is checked first. Throws [RecentLoginRequired] when Firebase
  /// needs the current password, or [AuthException] for other problems.
  Future<void> changePassword({
    required String newPassword,
    String? currentPassword,
  });
}
