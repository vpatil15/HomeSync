import 'package:flutter/material.dart';

/// The logged-in person's account details and app preferences.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.dateOfBirth,
    this.householdId,
    this.notifications = const NotificationSettings(),
    this.themeMode = ThemeMode.system,
    this.isPremium = false,
  });

  final String uid;
  final String firstName;
  final String lastName;

  /// Always stored normalized (see normalizeEmail).
  final String email;
  final DateTime dateOfBirth;

  /// The household this person belongs to, or null before they create or
  /// join one.
  final String? householdId;
  final NotificationSettings notifications;
  final ThemeMode themeMode;

  /// Whether this person has HomeSync Premium (Finances, the calendar and
  /// Shopping). Payments are not set up yet, so it is a switch in Settings.
  final bool isPremium;

  String get fullName => '$firstName $lastName';

  String get initials => '${firstName.isEmpty ? '' : firstName[0]}'
          '${lastName.isEmpty ? '' : lastName[0]}'
      .toUpperCase();

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    String? householdId,
    bool clearHousehold = false,
    NotificationSettings? notifications,
    ThemeMode? themeMode,
    bool? isPremium,
  }) {
    return UserProfile(
      uid: uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      householdId: clearHousehold ? null : householdId ?? this.householdId,
      notifications: notifications ?? this.notifications,
      themeMode: themeMode ?? this.themeMode,
      isPremium: isPremium ?? this.isPremium,
    );
  }
}

/// Which reminders the person wants. Chore and bill reminders are scheduled
/// on the phone (see features/notifications).
class NotificationSettings {
  const NotificationSettings({
    this.choreReminders = true,
    this.billReminders = true,
    this.shoppingUpdates = true,
  });

  final bool choreReminders;
  final bool billReminders;
  final bool shoppingUpdates;

  NotificationSettings copyWith({
    bool? choreReminders,
    bool? billReminders,
    bool? shoppingUpdates,
  }) {
    return NotificationSettings(
      choreReminders: choreReminders ?? this.choreReminders,
      billReminders: billReminders ?? this.billReminders,
      shoppingUpdates: shoppingUpdates ?? this.shoppingUpdates,
    );
  }
}
