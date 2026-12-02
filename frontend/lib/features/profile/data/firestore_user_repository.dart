import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import 'user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  DocumentReference<Map<String, dynamic>> _photo(
          String householdId, String uid) =>
      _firestore
          .collection('households')
          .doc(householdId)
          .collection('memberPhotos')
          .doc(uid);

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    // Only saved changes are passed on. Otherwise, right after joining a
    // household, the app would open it before Firebase has recorded the
    // membership, be refused, and treat that as being removed.
    return _users
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.hasPendingWrites)
        .map((snapshot) =>
            snapshot.exists ? _fromDoc(uid, snapshot.data()!) : null);
  }

  @override
  Future<void> createProfile(UserProfile profile) {
    return _users.doc(profile.uid).set({
      ..._toMap(profile),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateProfile(UserProfile profile) {
    // householdId is left out: it only changes through household actions.
    return _users.doc(profile.uid).update(_toMap(profile)
      ..remove('householdId')
      ..remove('email'));
  }

  @override
  Future<void> clearHousehold(String uid) {
    return _users.doc(uid).update({'householdId': null});
  }

  // ---------- Profile picture ----------

  @override
  Stream<Uint8List?> watchPhoto(String householdId, String uid) {
    return _photo(householdId, uid).snapshots().map((doc) {
      final image = doc.data()?['image'];
      return image is Blob ? image.bytes : null;
    });
  }

  @override
  Future<void> savePhoto(String householdId, String uid, Uint8List jpeg) {
    return _photo(householdId, uid).set({'image': Blob(jpeg)});
  }

  @override
  Future<void> deletePhoto(String householdId, String uid) {
    return _photo(householdId, uid).delete();
  }

  static Map<String, dynamic> _toMap(UserProfile profile) {
    return {
      'firstName': profile.firstName,
      'lastName': profile.lastName,
      'email': profile.email,
      'dateOfBirth': Timestamp.fromDate(profile.dateOfBirth),
      'householdId': profile.householdId,
      'notifications': {
        'choreReminders': profile.notifications.choreReminders,
        'billReminders': profile.notifications.billReminders,
        'shoppingUpdates': profile.notifications.shoppingUpdates,
      },
      'themeMode': profile.themeMode.name,
      'isPremium': profile.isPremium,
    };
  }

  static UserProfile _fromDoc(String uid, Map<String, dynamic> data) {
    final notifications =
        (data['notifications'] as Map<String, dynamic>?) ?? const {};
    return UserProfile(
      uid: uid,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      dateOfBirth:
          (data['dateOfBirth'] as Timestamp?)?.toDate() ?? DateTime(2000),
      householdId: data['householdId'] as String?,
      notifications: NotificationSettings(
        choreReminders: notifications['choreReminders'] as bool? ?? true,
        billReminders: notifications['billReminders'] as bool? ?? true,
        shoppingUpdates: notifications['shoppingUpdates'] as bool? ?? true,
      ),
      themeMode:
          ThemeMode.values.asNameMap()[data['themeMode']] ?? ThemeMode.system,
      isPremium: data['isPremium'] as bool? ?? false,
    );
  }
}
