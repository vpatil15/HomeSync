import '../../../shared/utils/money.dart';
import '../../chores/models/chore.dart';
import '../../expenses/models/bill.dart';
import '../../profile/models/user_profile.dart';

/// One reminder the phone should show at [time].
class Reminder {
  const Reminder({
    required this.time,
    required this.title,
    required this.body,
  });

  final DateTime time;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.time == time &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(time, title, body);

  @override
  String toString() => 'Reminder($time, $title, $body)';
}

/// Reminders go off at 9 AM each day, and approval nudges also at 6 PM.
const reminderHour = 9;
const reminderMinute = 0;
const reminderEveningHour = 18;

/// Phones only keep a limited number of scheduled reminders (64 on iPhone),
/// so we keep the soonest ones.
const maxReminders = 50;

/// Works out which reminders the logged-in person should get, based on their
/// Settings switches.
///
/// Chore reminders (for tasks they work on, or must approve):
/// - 9 AM on the due date: "Due today".
/// - Overdue tasks: the next 9 AM.
/// - Tasks waiting for their approval: the next 9 AM or 6 PM.
///
/// Bill reminders (for bills they share):
/// - 9 AM the day before, and 9 AM on the due date.
/// - Overdue bills: the next 9 AM.
List<Reminder> planReminders({
  required DateTime now,
  required String memberId,
  required NotificationSettings settings,
  required List<Chore> chores,
  required List<Bill> bills,
  required String Function(String memberId) nameOf,
}) {
  final reminders = <Reminder>[];
  final today = DateTime(now.year, now.month, now.day);

  DateTime at(DateTime day, int hour, [int minute = 0]) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  /// The daily reminder time on [day].
  DateTime remindOn(DateTime day) => at(day, reminderHour, reminderMinute);

  /// The next reminder time that is still ahead of [now].
  DateTime nextMorning() {
    final morning = remindOn(today);
    return morning.isAfter(now)
        ? morning
        : remindOn(DateTime(today.year, today.month, today.day + 1));
  }

  /// The next 9 AM or 6 PM that is still ahead of [now].
  DateTime nextCheckIn() {
    final evening = at(today, reminderEveningHour);
    final morning = nextMorning();
    return evening.isAfter(now) && evening.isBefore(morning)
        ? evening
        : morning;
  }

  void add(DateTime time, String title, String body) {
    if (time.isAfter(now)) {
      reminders.add(Reminder(time: time, title: title, body: body));
    }
  }

  if (settings.choreReminders) {
    for (final chore in chores) {
      final due = DateTime(
          chore.dueDate.year, chore.dueDate.month, chore.dueDate.day);
      final mine = chore.collaboratorIds.contains(memberId);

      if (chore.status == ChoreStatus.open && mine) {
        if (due.isBefore(today)) {
          add(nextMorning(), 'Overdue: ${chore.title}',
              'This task was due ${_dayLabel(due, today)}. Mark it done when you finish.');
        } else {
          add(remindOn(due), 'Due today: ${chore.title}',
              'Mark it done in HomeSync when you finish.');
        }
      }

      if (chore.status == ChoreStatus.awaitingApproval &&
          chore.approverId == memberId &&
          chore.markedDoneById != memberId) {
        final who = chore.markedDoneById == null
            ? 'Someone'
            : nameOf(chore.markedDoneById!);
        add(nextCheckIn(), 'Approve: ${chore.title}',
            '$who marked it as completed and is waiting for your approval.');
      }
    }
  }

  if (settings.billReminders) {
    for (final bill in bills) {
      if (bill.isPaid || !bill.splitBetweenIds.contains(memberId)) continue;
      final due =
          DateTime(bill.dueDate.year, bill.dueDate.month, bill.dueDate.day);
      final amount = formatCents(bill.amountCents);
      if (due.isBefore(today)) {
        add(nextMorning(), '${bill.name} is overdue',
            '$amount was due ${_dayLabel(due, today)}.');
      } else {
        add(remindOn(DateTime(due.year, due.month, due.day - 1)),
            '${bill.name} is due tomorrow', '$amount is due tomorrow.');
        add(remindOn(due), '${bill.name} is due today',
            '$amount is due today.');
      }
    }
  }

  reminders.sort((a, b) => a.time.compareTo(b.time));
  return reminders.length > maxReminders
      ? reminders.sublist(0, maxReminders)
      : reminders;
}

String _dayLabel(DateTime day, DateTime today) {
  // Rounded, because a day can be 23 or 25 hours when the clocks change.
  final days = (today.difference(day).inHours / 24).round();
  if (days == 1) return 'yesterday';
  return '$days days ago';
}
