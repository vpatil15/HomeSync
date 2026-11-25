/// Emails an invitation to the person who was invited.
abstract class InviteEmailService {
  /// False until the email sender has been set up (see AppConfig).
  bool get isConfigured;

  /// Sends the invitation email for this member. Throws an
  /// [InviteEmailException] with a message to show if it fails.
  Future<void> send({required String householdId, required String memberId});
}

class InviteEmailException implements Exception {
  const InviteEmailException(this.message);

  final String message;

  @override
  String toString() => message;
}
