import '../../chores/models/chore.dart';
import '../../expenses/models/bill.dart';

/// One task on one day of the calendar.
class CalendarEntry {
  const CalendarEntry({required this.chore, required this.day});

  final Chore chore;

  /// The day it is due. For repeating tasks this can be a later copy of
  /// [Chore.dueDate].
  final DateTime day;

  /// True for the future copies of a repeating task (they become real tasks
  /// once the current one is approved).
  bool get isUpcomingRepeat => !_sameDay(day, chore.dueDate);
}

/// A short label for a task in a calendar box: the first letters of its
/// first two words ("Clean the Patio" -> "CT", "Dishes" -> "DI").
String taskInitials(String title) {
  final words = title.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '?';
  if (words.length == 1) {
    final word = words.first;
    return word.substring(0, word.length < 2 ? word.length : 2).toUpperCase();
  }
  return words.take(2).map((w) => w[0]).join().toUpperCase();
}

/// The calendar only uses the date, so every day is stored at midnight.
DateTime calendarDay(DateTime date) => DateTime(date.year, date.month, date.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The tasks [memberId] works on, grouped by the day they are due, from
/// [from] to [to]. Tasks other people work on are left out, so each person
/// sees only their own calendar.
Map<DateTime, List<CalendarEntry>> tasksByDay(
  List<Chore> chores,
  String memberId, {
  required DateTime from,
  required DateTime to,
}) {
  final start = calendarDay(from);
  final end = calendarDay(to);
  final days = <DateTime, List<CalendarEntry>>{};

  void add(Chore chore, DateTime day) {
    final key = calendarDay(day);
    if (key.isBefore(start) || key.isAfter(end)) return;
    days.putIfAbsent(key, () => []).add(CalendarEntry(chore: chore, day: key));
  }

  for (final chore in chores) {
    if (!chore.collaboratorIds.contains(memberId)) continue;
    add(chore, chore.dueDate);

    // A repeating task that is not done yet also shows on its next dates.
    // (Once approved, its next copy is saved as a new task.)
    if (!chore.isRepeating || chore.status == ChoreStatus.completed) continue;
    var next = chore;
    for (var i = 0; i < 400; i++) {
      next = next.copyWith(dueDate: next.nextDueDate());
      if (calendarDay(next.dueDate).isAfter(end)) break;
      add(chore, next.dueDate);
    }
  }

  for (final entries in days.values) {
    entries.sort((a, b) => a.chore.title.compareTo(b.chore.title));
  }
  return days;
}

/// One unpaid bill on one day of the calendar.
class BillCalendarEntry {
  const BillCalendarEntry({required this.bill, required this.day});

  final Bill bill;

  /// The day it is due. For repeating bills this can be a later date than
  /// [Bill.dueDate].
  final DateTime day;

  /// True for the future dates of a repeating bill (it moves there once the
  /// current one is paid).
  bool get isUpcomingRepeat => !_sameDay(day, bill.dueDate);
}

/// The unpaid bills [memberId] shares, grouped by the day they are due, from
/// [from] to [to]. Repeating bills also show on their next due dates.
Map<DateTime, List<BillCalendarEntry>> billsByDay(
  List<Bill> bills,
  String memberId, {
  required DateTime from,
  required DateTime to,
}) {
  final start = calendarDay(from);
  final end = calendarDay(to);
  final days = <DateTime, List<BillCalendarEntry>>{};

  void add(Bill bill, DateTime day) {
    final key = calendarDay(day);
    if (key.isBefore(start) || key.isAfter(end)) return;
    days
        .putIfAbsent(key, () => [])
        .add(BillCalendarEntry(bill: bill, day: key));
  }

  for (final bill in bills) {
    if (bill.isPaid || !bill.splitBetweenIds.contains(memberId)) continue;
    add(bill, bill.dueDate);
    if (!bill.isRepeating) continue;
    var next = bill;
    for (var i = 0; i < 400; i++) {
      next = next.copyWith(dueDate: next.nextDueDate());
      if (calendarDay(next.dueDate).isAfter(end)) break;
      add(bill, next.dueDate);
    }
  }

  for (final entries in days.values) {
    entries.sort((a, b) => a.bill.name.compareTo(b.bill.name));
  }
  return days;
}
