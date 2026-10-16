import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/app.dart';
import 'package:homesync/features/dashboard/screens/dashboard_screen.dart';

void main() {
  Future<void> enter(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), text);
  }

  testWidgets('sign up returns to login, then login opens dashboard',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const HomeSyncApp());

    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);

    await enter(tester, 'First Name', 'Ada');
    await enter(tester, 'Last Name', 'Lovelace');
    await enter(tester, 'Email ID', 'ada@example.com');
    await tester.tap(find.widgetWithText(TextFormField, 'Date of Birth'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await enter(tester, 'Password', 'secret1');
    await enter(tester, 'Confirm Password', 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Account created. Please log in.'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);

    await enter(tester, 'Password', 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text('Welcome, Ada!'), findsOneWidget);
  });

  testWidgets('sign up shows errors for empty and mismatched fields',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const HomeSyncApp());
    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();

    await enter(tester, 'Password', 'secret1');
    await enter(tester, 'Confirm Password', 'secret2');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your first name'), findsOneWidget);
    expect(find.text('Please select your date of birth'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('login rejects unknown account', (tester) async {
    await tester.pumpWidget(const HomeSyncApp());
    await enter(tester, 'Email ID', 'nobody@example.com');
    await enter(tester, 'Password', 'whatever');
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });
}
