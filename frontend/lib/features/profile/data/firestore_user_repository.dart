import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import 'user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _users = (firestore ?? FirebaseFirestore.instance).collection('users');

  final CollectionReference<Map<String, dynamic>> _users;

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    return _users.doc(uid).snapshots().map(
        (snapshot) => snapshot.exists ? _fromDoc(uid, snapshot.data()!) : null);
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
    );
  }
}
