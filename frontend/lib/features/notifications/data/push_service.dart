/// Push notifications through Firebase Cloud Messaging. The app only signs
/// each phone up; Cloud Functions (backend/functions/notifications.js) send
/// the notifications when something changes in the household.
abstract class PushService {
  /// Lets this phone receive notifications for the logged-in person.
  Future<void> register(String uid);

  /// Stops this phone receiving the person's notifications. Called before
  /// logging out, so the next person on this phone doesn't get them.
  Future<void> unregister(String uid);
}

/// Does nothing. Used in tests and when push is not set up.
class NoPushService implements PushService {
  const NoPushService();

  @override
  Future<void> register(String uid) async {}

  @override
  Future<void> unregister(String uid) async {}
}
