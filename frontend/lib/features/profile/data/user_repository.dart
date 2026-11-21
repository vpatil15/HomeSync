import 'dart:typed_data';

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

  /// The person's profile picture, or null if they have none. Pictures are
  /// stored with the household so every member can see them
  /// (Firestore: households/{householdId}/memberPhotos/{uid}).
  Stream<Uint8List?> watchPhoto(String householdId, String uid);

  Future<void> savePhoto(String householdId, String uid, Uint8List jpeg);

  Future<void> deletePhoto(String householdId, String uid);
}
