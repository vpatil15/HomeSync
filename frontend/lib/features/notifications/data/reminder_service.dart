import '../logic/reminder_plan.dart';

/// Schedules reminders on this phone. Everything happens on the device, so
/// no server is needed.
abstract class ReminderService {
  /// Asks the person to allow notifications (only the first time; after that
  /// the phone remembers their answer). Returns whether they are allowed.
  Future<bool> requestPermission();

  /// Removes every scheduled reminder and schedules [reminders] instead.
  Future<void> replaceAll(List<Reminder> reminders);

  /// Opens this app's page in the phone's Settings.
  Future<void> openSettings();
}

/// Does nothing. Used in tests.
class NoReminderService implements ReminderService {
  const NoReminderService();

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {}

  @override
  Future<void> openSettings() async {}
}
