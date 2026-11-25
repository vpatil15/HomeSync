import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/household/models/household_member.dart';

import 'helpers.dart';

void main() {
  testWidgets('a member invited elsewhere can switch households',
      (tester) async {
    final setup = householdWithAda();
    final backend = setup.backend;
    // Alex already lives in Ada's household...
    final alexUid =
        backend.addUser(firstName: 'Alex', email: 'alex@example.com');
    backend.users[alexUid] =
        backend.users[alexUid]!.copyWith(householdId: setup.householdId);
    // ...and Bea invites Alex to the Beach House.
    final beaUid = backend.addUser(firstName: 'Bea', email: 'bea@example.com');
    final beach = backend.addHousehold(beaUid, name: 'Beach House');
    backend.addMember(beach,
        name: 'Alex', email: 'alex@example.com', status: MemberStatus.invited);
    backend.logIn(alexUid);

    await pumpApp(tester, backend);
    await openTab(tester, 'Settings');
    expect(find.text('Someone invited you to join Beach House'), findsOneWidget);

    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(find.text('Join Beach House?'), findsOneWidget);
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Join')));
    await tester.pumpAndSettle();

    expect(backend.users[alexUid]!.householdId, beach);
    expect(backend.members[beach]!['alex@example.com']!.status,
        MemberStatus.active);
    expect(backend.members[setup.householdId]!['alex@example.com'], isNull);
    expect(find.text('Welcome to Beach House!'), findsOneWidget);
  });

  testWidgets('an owner with housemates is told why they cannot switch',
      (tester) async {
    final setup = householdWithAda();
    final backend = setup.backend;
    final beaUid = backend.addUser(firstName: 'Bea', email: 'bea@example.com');
    final beach = backend.addHousehold(beaUid, name: 'Beach House');
    backend.addMember(beach,
        name: 'Ada', email: 'ada@example.com', status: MemberStatus.invited);

    await pumpApp(tester, backend);
    await openTab(tester, 'Settings');
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    expect(find.text('You own Test Home'), findsOneWidget);
    expect(backend.users[setup.adaUid]!.householdId, setup.householdId);
  });
  testWidgets('someone who joined but lost the link can rejoin',
      (tester) async {
    final setup = householdWithAda();
    final backend = setup.backend;
    // Hinali is an active member, but her profile has no household (what
    // happened when the app opened the household before the join was saved).
    final hinaliUid =
        backend.addUser(firstName: 'Hinali', email: 'hinali@example.com');
    backend.addMember(setup.householdId,
        name: 'Hinali', email: 'hinali@example.com');
    backend.logIn(hinaliUid);

    await pumpApp(tester, backend);
    expect(find.text("You're already a member of this household."),
        findsOneWidget);
    await tester.tap(find.text('Rejoin'));
    await tester.pumpAndSettle();

    expect(backend.users[hinaliUid]!.householdId, setup.householdId);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });
}
