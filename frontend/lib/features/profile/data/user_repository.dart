import '../models/user_profile.dart';

/// Stores each person's profile and preferences (Firestore: users/{uid}).
abstract class UserRepository {
  /// Emits the profile whenever it changes, or null if it does not exist yet.
  Stream<UserProfile?> watchProfile(String uid);

  /// Creates the profile right after sign up.
  Future<void> createProfile(UserProfile profile);

  /// Saves name, date of birth, notification and theme changes.
  Future<void> updateProfile(UserProfile profile);

  /// Forgets the profile's household, e.g. after the person was removed
  /// from it by the owner.
  Future<void> clearHousehold(String uid);
}
