import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/chores/models/chore.dart';

import 'helpers.dart';

void main() {
  testWidgets('the owner deletes the household and lands on setup',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('Delete household'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Test Home?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(setup.backend.households[setup.householdId], isNull);
    expect(setup.backend.users[setup.adaUid]!.householdId, isNull);
    expect(find.text("Let's set up your home"), findsOneWidget);
  });

  testWidgets('a member creates a new household and leaves the old one',
      (tester) async {
    final setup = householdWithAda();
    final backend = setup.backend;
    final alexUid =
        backend.addUser(firstName: 'Alex', email: 'alex@example.com');
    backend.users[alexUid] =
        backend.users[alexUid]!.copyWith(householdId: setup.householdId);
    backend.logIn(alexUid);
    await pumpApp(tester, backend);
    await openTab(tester, 'Settings');

    // Members cannot delete the household.
    expect(find.text('Delete household'), findsNothing);
    await tester.tap(find.text('Create a new household'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Household name'), 'Alex Flat');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    final newId = backend.users[alexUid]!.householdId!;
    expect(newId, isNot(setup.householdId));
    expect(backend.households[newId]!.name, 'Alex Flat');
    expect(backend.members[setup.householdId]!['alex@example.com'], isNull);
  });

  testWidgets('anyone can delete a task once it is approved', (tester) async {
    final setup = householdWithAda();
    setup.backend.chores[setup.householdId]!['c1'] = Chore(
      id: 'c1',
      title: 'Mop the floor',
      dueDate: DateTime.now(),
      repeat: ChoreRepeat.never,
      difficulty: ChoreDifficulty.easy,
      collaboratorIds: const ['alex@example.com'],
      approverId: 'alex@example.com',
      status: ChoreStatus.completed,
    );
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Chores');
    await tester.tap(find.text('Mop the floor'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete Task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(setup.backend.chores[setup.householdId], isEmpty);
    expect(find.text('Task deleted'), findsOneWidget);
  });
}
