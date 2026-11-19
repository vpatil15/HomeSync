import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/bulletin_board/presentation/screens/bulletin_board_screen.dart';
import 'package:homesync/features/household/screens/household_setup_screen.dart';

import 'fakes/fake_backend.dart';
import 'helpers.dart';

void main() {
  testWidgets(
      'sign up returns to login; first login sets up a household, then the '
      'app opens', (tester) async {
    final backend = FakeBackend();
    await pumpApp(tester, backend);

    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);

    await enterField(tester, 'First Name', 'Ada');
    await enterField(tester, 'Last Name', 'Lovelace');
    await enterField(tester, 'Email ID', 'Ada@Example.com');
    await tester.tap(find.widgetWithText(TextFormField, 'Date of Birth'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await enterField(tester, 'Password', 'secret1');
    await enterField(tester, 'Confirm Password', 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    // Back on login, logged out, with the email filled in.
    expect(find.text('Account created. Please log in.'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);
    expect(backend.currentUid, isNull);
    expect(backend.users.values.single.firstName, 'Ada');

    await enterField(tester, 'Password', 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();

    expect(find.byType(HouseholdSetupScreen), findsOneWidget);
    await tester.tap(find.text('Create Household'));
    await tester.pumpAndSettle();

    expect(find.byType(BulletinBoardScreen), findsOneWidget);
    expect(backend.households.values.single.name, "Ada's Home");
  });

  testWidgets('sign up shows errors for empty and mismatched fields',
      (tester) async {
    await pumpApp(tester, FakeBackend());
    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();

    await enterField(tester, 'Password', 'secret1');
    await enterField(tester, 'Confirm Password', 'secret2');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your first name'), findsOneWidget);
    expect(find.text('Please select your date of birth'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('login rejects unknown account', (tester) async {
    await pumpApp(tester, FakeBackend());
    await enterField(tester, 'Email ID', 'nobody@example.com');
    await enterField(tester, 'Password', 'whatever');
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('an invited person can join the household after logging in',
      (tester) async {
    final setup = householdWithAda();
    final backend = setup.backend;
    final priyaUid =
        backend.addUser(firstName: 'Priya', email: 'priya@example.com');
    backend.logIn(priyaUid);
    await pumpApp(tester, backend);

    expect(find.text('Test Home'), findsOneWidget);
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    expect(find.byType(BulletinBoardScreen), findsOneWidget);
    expect(backend.users[priyaUid]!.householdId, setup.householdId);
  });
}
