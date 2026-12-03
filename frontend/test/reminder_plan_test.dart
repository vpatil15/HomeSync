import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/chores/models/chore.dart';
import 'package:homesync/features/expenses/models/bill.dart';
import 'package:homesync/features/expenses/models/expense.dart';
import 'package:homesync/features/notifications/logic/reminder_plan.dart';
import 'package:homesync/features/profile/models/user_profile.dart';

const me = 'me@example.com';
const sam = 'sam@example.com';

// Monday 1 June 2026, 8:00 AM.
final now = DateTime(2026, 6, 1, 8);

Chore chore(String title, DateTime due,
        {List<String> collaborators = const [me],
        String approver = sam,
        ChoreStatus status = ChoreStatus.open,
        String? markedDoneBy}) =>
    Chore(
      title: title,
      dueDate: due,
      repeat: ChoreRepeat.never,
      difficulty: ChoreDifficulty.easy,
      collaboratorIds: collaborators,
      approverId: approver,
      status: status,
      markedDoneById: markedDoneBy,
    );

Bill bill(String name, DateTime due,
        {List<String> splitBetween = const [me, sam], bool isPaid = false}) =>
    Bill(
      name: name,
      amountCents: 120000,
      dueDate: due,
      repeat: BillRepeat.monthly,
      category: ExpenseCategory.values.first,
      splitBetweenIds: splitBetween,
      isPaid: isPaid,
    );

List<Reminder> plan({
  DateTime? at,
  NotificationSettings settings = const NotificationSettings(),
  List<Chore> chores = const [],
  List<Bill> bills = const [],
}) =>
    planReminders(
      now: at ?? now,
      memberId: me,
      settings: settings,
      chores: chores,
      bills: bills,
      nameOf: (id) => id == sam ? 'Sam' : 'Someone',
    );

void main() {
  test('my chore is reminded at 9 AM on its due date', () {
    final reminders = plan(chores: [chore('Dishes', DateTime(2026, 6, 3))]);
    expect(reminders, hasLength(1));
    expect(reminders.single.time, DateTime(2026, 6, 3, 9));
    expect(reminders.single.title, 'Due today: Dishes');
  });

  test('chores I am not working on, or already done, are skipped', () {
    final reminders = plan(chores: [
      chore('Not mine', DateTime(2026, 6, 3), collaborators: [sam]),
      chore('Done', DateTime(2026, 6, 3), status: ChoreStatus.completed),
      chore('Waiting', DateTime(2026, 6, 3),
          status: ChoreStatus.awaitingApproval, markedDoneBy: me),
    ]);
    expect(reminders, isEmpty);
  });

  test('an overdue chore is reminded the next morning', () {
    final reminders = plan(
        at: DateTime(2026, 6, 1, 16),
        chores: [chore('Trash', DateTime(2026, 5, 30))]);
    expect(reminders.single.time, DateTime(2026, 6, 2, 9));
    expect(reminders.single.title, 'Overdue: Trash');
    expect(reminders.single.body, contains('2 days ago'));
  });

  test('a chore due today after 9 AM has no reminder left', () {
    final reminders = plan(
        at: DateTime(2026, 6, 1, 16),
        chores: [chore('Laundry', DateTime(2026, 6, 1))]);
    expect(reminders, isEmpty);
  });

  test('the approver is nudged at the next 9 AM or 6 PM', () {
    final waiting = chore('Vacuum', DateTime(2026, 6, 1),
        collaborators: [sam],
        approver: me,
        status: ChoreStatus.awaitingApproval,
        markedDoneBy: sam);
    final morning = plan(chores: [waiting]);
    expect(morning.single.time, DateTime(2026, 6, 1, 9));
    expect(morning.single.title, 'Approve: Vacuum');
    expect(morning.single.body, startsWith('Sam marked it'));

    final evening = plan(at: DateTime(2026, 6, 1, 16), chores: [waiting]);
    expect(evening.single.time, DateTime(2026, 6, 1, 18));

    final night = plan(at: DateTime(2026, 6, 1, 20), chores: [waiting]);
    expect(night.single.time, DateTime(2026, 6, 2, 9));
  });

  test('a bill is reminded the day before and on the due date', () {
    final reminders = plan(bills: [bill('Rent', DateTime(2026, 6, 5))]);
    expect(reminders.map((r) => r.time),
        [DateTime(2026, 6, 4, 9), DateTime(2026, 6, 5, 9)]);
    expect(reminders.first.title, 'Rent is due tomorrow');
    expect(reminders.last.title, 'Rent is due today');
    expect(reminders.first.body, contains('1,200.00'));
  });

  test('an overdue bill is reminded the next morning', () {
    final reminders = plan(bills: [bill('Wi-Fi', DateTime(2026, 5, 31))]);
    expect(reminders.single.time, DateTime(2026, 6, 1, 9));
    expect(reminders.single.title, 'Wi-Fi is overdue');
    expect(reminders.single.body, contains('yesterday'));
  });

  test('paid bills and bills I do not share are skipped', () {
    final reminders = plan(bills: [
      bill('Paid', DateTime(2026, 6, 5), isPaid: true),
      bill('Not mine', DateTime(2026, 6, 5), splitBetween: [sam]),
    ]);
    expect(reminders, isEmpty);
  });

  test('switching a reminder type off in Settings removes it', () {
    final chores = [chore('Dishes', DateTime(2026, 6, 3))];
    final bills = [bill('Rent', DateTime(2026, 6, 5))];
    expect(
        plan(
            settings: const NotificationSettings(choreReminders: false),
            chores: chores,
            bills: bills),
        everyElement(isA<Reminder>()
            .having((r) => r.title, 'title', startsWith('Rent'))));
    expect(
        plan(
            settings: const NotificationSettings(billReminders: false),
            chores: chores,
            bills: bills),
        everyElement(isA<Reminder>()
            .having((r) => r.title, 'title', startsWith('Due today'))));
  });

  test('keeps only the soonest reminders, in time order', () {
    final chores = [
      for (var day = 60; day >= 1; day--)
        chore('Task $day', DateTime(2026, 6, 1 + day)),
    ];
    final reminders = plan(chores: chores);
    expect(reminders, hasLength(maxReminders));
    expect(reminders.first.title, 'Due today: Task 1');
    expect(reminders.last.title, 'Due today: Task $maxReminders');
  });
}
