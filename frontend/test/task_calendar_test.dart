import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/calendar/logic/task_calendar.dart';
import 'package:homesync/features/chores/models/chore.dart';
import 'package:homesync/features/expenses/models/bill.dart';
import 'package:homesync/features/expenses/models/expense.dart';

import 'helpers.dart';

Chore chore(
  String title, {
  required DateTime due,
  List<String> people = const ['ada@example.com'],
  ChoreRepeat repeat = ChoreRepeat.never,
  ChoreStatus status = ChoreStatus.open,
}) {
  return Chore(
    id: title,
    title: title,
    dueDate: due,
    repeat: repeat,
    difficulty: ChoreDifficulty.easy,
    collaboratorIds: people,
    approverId: people.first,
    status: status,
  );
}

Bill bill(
  String name, {
  required DateTime due,
  List<String> people = const ['ada@example.com', 'alex@example.com'],
  BillRepeat repeat = BillRepeat.never,
  bool paid = false,
}) {
  return Bill(
    id: name,
    name: name,
    amountCents: 12000,
    dueDate: due,
    repeat: repeat,
    category: ExpenseCategory.utilities,
    splitBetweenIds: people,
    isPaid: paid,
  );
}

void main() {
  final jan1 = DateTime(2027, 1, 1);

  test('task initials for the calendar boxes', () {
    expect(taskInitials('Clean the Patio'), 'CT');
    expect(taskInitials('dishes'), 'DI');
    expect(taskInitials('  Take   out trash '), 'TO');
    expect(taskInitials('X'), 'X');
  });

  test('only tasks I work on appear, on their due day', () {
    final days = tasksByDay(
      [
        chore('Mine', due: DateTime(2027, 1, 5)),
        chore('Alex only', due: DateTime(2027, 1, 5), people: ['alex@x.com']),
      ],
      'ada@example.com',
      from: jan1,
      to: DateTime(2027, 1, 31),
    );
    expect(days.keys, [DateTime(2027, 1, 5)]);
    expect(days[DateTime(2027, 1, 5)]!.single.chore.title, 'Mine');
  });

  test('repeating tasks also show on their next dates until done', () {
    final weekly = chore('Bins',
        due: DateTime(2027, 1, 4), repeat: ChoreRepeat.weekly);
    final days = tasksByDay([weekly], 'ada@example.com',
        from: jan1, to: DateTime(2027, 1, 31));
    expect(days.keys, [
      DateTime(2027, 1, 4),
      DateTime(2027, 1, 11),
      DateTime(2027, 1, 18),
      DateTime(2027, 1, 25),
    ]);
    expect(days[DateTime(2027, 1, 11)]!.single.isUpcomingRepeat, isTrue);

    // Once approved, only the completed day stays (the next copy is a new
    // task).
    final done = tasksByDay(
        [weekly.copyWith(status: ChoreStatus.completed)], 'ada@example.com',
        from: jan1, to: DateTime(2027, 1, 31));
    expect(done.keys, [DateTime(2027, 1, 4)]);
  });

  test('unpaid bills I share appear on their due days', () {
    final days = billsByDay(
      [
        bill('Wi-Fi', due: DateTime(2027, 1, 10), repeat: BillRepeat.monthly),
        bill('Old rent', due: DateTime(2027, 1, 3), paid: true),
        bill('Alex gym', due: DateTime(2027, 1, 10), people: ['alex@x.com']),
      ],
      'ada@example.com',
      from: jan1,
      to: DateTime(2027, 3, 31),
    );
    expect(days.keys, [
      DateTime(2027, 1, 10),
      DateTime(2027, 2, 10),
      DateTime(2027, 3, 10),
    ]);
    expect(days[DateTime(2027, 1, 10)]!.single.bill.name, 'Wi-Fi');
    expect(days[DateTime(2027, 1, 10)]!.single.isUpcomingRepeat, isFalse);
    expect(days[DateTime(2027, 2, 10)]!.single.isUpcomingRepeat, isTrue);
  });

  testWidgets('the calendar button shows only my tasks for today',
      (tester) async {
    final setup = householdWithAda();
    final today = DateTime.now();
    setup.backend.chores[setup.householdId]!
      ..['c1'] = chore('Water plants', due: today)
      ..['c2'] = chore('Alex task', due: today, people: ['alex@example.com']);
    await pumpApp(tester, setup.backend);

    // Log out moved to Settings; the top bar has the calendar instead.
    expect(find.byTooltip('Log out'), findsNothing);
    await tester.tap(find.byTooltip('My calendar'));
    await tester.pumpAndSettle();

    expect(find.text('My tasks and bills'), findsOneWidget);
    expect(find.text('Water plants'), findsOneWidget);
    expect(find.text('Alex task'), findsNothing);

    // Tapping a task opens its details.
    await tester.tap(find.text('Water plants'));
    await tester.pumpAndSettle();
    expect(find.text('Task Details'), findsOneWidget);
  });

  testWidgets('bills I share show in the calendar and open their details',
      (tester) async {
    final setup = householdWithAda();
    setup.backend.bills[setup.householdId] = {
      'b1': bill('Electricity', due: DateTime.now()),
    };
    await pumpApp(tester, setup.backend);

    await tester.tap(find.byTooltip('My calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Electricity'), findsOneWidget);
    expect(find.textContaining(r'Your share $60.00'), findsOneWidget);

    await tester.tap(find.text('Electricity'));
    await tester.pumpAndSettle();
    expect(find.text('My tasks and bills'), findsNothing);
    expect(find.text('Electricity'), findsWidgets);
  });
}
