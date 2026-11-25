import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/chores/models/chore.dart';

import 'helpers.dart';

void main() {
  testWidgets('create a task with an invited collaborator', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Chores');
    expect(find.text('No tasks yet'), findsOneWidget);

    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();

    // Saving an empty form shows the missing fields.
    await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a task name'), findsOneWidget);
    expect(find.text('Please select a due date'), findsOneWidget);

    await enterField(tester, 'Task Name', 'Clean the kitchen');
    await tester.tap(find.widgetWithText(TextFormField, 'Due Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hard'));
    // Invited people are suggested as collaborators too.
    await tester.tap(find.widgetWithText(FilterChip, 'Priya (invited)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
    await tester.pumpAndSettle();

    expect(find.text('Clean the kitchen'), findsOneWidget);
    final chore = setup.backend.chores[setup.householdId]!.values.single;
    expect(chore.difficulty, ChoreDifficulty.hard);
    expect(chore.collaboratorIds, ['ada@example.com', 'priya@example.com']);
    expect(chore.approverId, 'ada@example.com');
  });

  testWidgets('anyone in the household can be the approver', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Chores');
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();

    await enterField(tester, 'Task Name', 'Water the plants');
    await tester.tap(find.widgetWithText(TextFormField, 'Due Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Alex is not a collaborator, but is listed as an approver.
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Priya (invited)'), findsWidgets);
    await tester.tap(find.text('Alex').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
    await tester.pumpAndSettle();

    final chore = setup.backend.chores[setup.householdId]!.values.single;
    expect(chore.collaboratorIds, ['ada@example.com']);
    expect(chore.approverId, 'alex@example.com');
  });

  testWidgets('invite someone new straight from the collaborator list',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Chores');
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invite someone'));
    await tester.pumpAndSettle();
    await enterField(tester, 'Name', 'Sam');
    await enterField(tester, 'Email ID', 'sam@example.com');
    await tester.tap(find.text('Send Invite'));
    await tester.pumpAndSettle();

    // Sam is now in the household and already selected for this task.
    final samChip = tester
        .widget<FilterChip>(find.widgetWithText(FilterChip, 'Sam (invited)'));
    expect(samChip.selected, isTrue);
    expect(setup.backend.members[setup.householdId]!['sam@example.com'],
        isNotNull);
  });

  testWidgets('task details: mark done, change approver, approve',
      (tester) async {
    final setup = householdWithAda();
    setup.backend.chores[setup.householdId]!['c1'] = Chore(
      id: 'c1',
      title: 'Vacuum',
      dueDate: DateTime.now(),
      repeat: ChoreRepeat.weekly,
      difficulty: ChoreDifficulty.medium,
      collaboratorIds: const ['ada@example.com', 'alex@example.com'],
      approverId: 'alex@example.com',
    );
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Chores');
    await tester.tap(find.text('Vacuum'));
    await tester.pumpAndSettle();

    expect(find.text('Every week'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);

    await tester.tap(find.text('Mark as Completed'));
    await tester.pumpAndSettle();
    // Alex is the approver, so Ada only sees that it is waiting.
    expect(find.text('Waiting for Alex to approve this task.'), findsOneWidget);

    // Make Ada the approver, then approve.
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Ada (you)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();

    expect(find.text('Approved by Ada (you).'), findsOneWidget);
    // The weekly task's next copy was added.
    final chores = setup.backend.chores[setup.householdId]!.values;
    expect(chores.where((c) => c.status == ChoreStatus.open), hasLength(1));
  });

  testWidgets('hand over a task to another person', (tester) async {
    final setup = householdWithAda();
    setup.backend.chores[setup.householdId]!['c1'] = Chore(
      id: 'c1',
      title: 'Laundry',
      dueDate: DateTime.now(),
      repeat: ChoreRepeat.never,
      difficulty: ChoreDifficulty.easy,
      collaboratorIds: const ['ada@example.com'],
      approverId: 'ada@example.com',
    );
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Chores');
    await tester.tap(find.text('Laundry'));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Hand Over (I can't do it)"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Alex'));
    await tester.pumpAndSettle();

    final chore = setup.backend.chores[setup.householdId]!['c1']!;
    expect(chore.collaboratorIds, ['alex@example.com']);
    expect(chore.approverId, 'alex@example.com');
    expect(find.text('Only collaborators can mark this task as completed.'),
        findsOneWidget);
  });
}
