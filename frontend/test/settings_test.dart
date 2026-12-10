import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/auth/screens/login_screen.dart';
import 'package:homesync/features/household/models/household_member.dart';

import 'helpers.dart';

void main() {
  testWidgets('invite someone from Settings; they show up as a member',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    expect(find.text('2 people live here · 1 invited'), findsOneWidget);

    await tester.tap(find.text('Invite someone'));
    await tester.pumpAndSettle();

    // The invite form checks the email.
    await enterField(tester, 'Name', 'Alex Again');
    await enterField(tester, 'Email ID', 'alex@example.com');
    await tester.tap(find.text('Send Invite'));
    await tester.pumpAndSettle();
    expect(find.text('Already in the household or invited'), findsOneWidget);

    await enterField(tester, 'Name', 'Sam');
    await enterField(tester, 'Email ID', 'Sam@Example.com');
    await tester.tap(find.text('Send Invite'));
    await tester.pumpAndSettle();

    expect(find.text('2 people live here · 2 invited'), findsOneWidget);
    final sam = setup.backend.members[setup.householdId]!['sam@example.com']!;
    expect(sam.name, 'Sam');
    expect(sam.status, MemberStatus.invited);

    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    expect(find.text('sam@example.com'), findsOneWidget);
    expect(
        find.text('Invited · use Share to send the invite'), findsNWidgets(2));
  });

  testWidgets('inviting emails the person; resend from the members list',
      (tester) async {
    final setup = householdWithAda();
    setup.backend.inviteEmails.isConfigured = true;
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invite'));
    await tester.pumpAndSettle();
    await enterField(tester, 'Name', 'Sam');
    await enterField(tester, 'Email ID', 'sam@example.com');
    await tester.tap(find.text('Send Invite'));
    await tester.pumpAndSettle();

    expect(setup.backend.inviteEmails.sentTo, ['sam@example.com']);
    expect(find.text('Invite sent to sam@example.com'), findsOneWidget);
    expect(find.text('Invited · email sent'), findsOneWidget);

    // A failed resend is shown on the list and explained.
    setup.backend.inviteEmails.failWith = 'No connection. The email was not sent.';
    await tester.tap(find.byTooltip('Invite options').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resend invite email'));
    await tester.pumpAndSettle();
    expect(find.text('No connection. The email was not sent.'), findsOneWidget);
    expect(find.text('Invited · email not sent, try resend'), findsOneWidget);
  });

  testWidgets('owner can cancel an invitation', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Cancel invite'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel Invite'));
    await tester.pumpAndSettle();

    expect(find.text('priya@example.com'), findsNothing);
  });

  testWidgets('save the household address', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');
    expect(find.text('Add your address'), findsOneWidget);

    await tester.tap(find.text('Test Home'));
    await tester.pumpAndSettle();
    expect(find.text('2 people live here'), findsOneWidget);

    await enterField(tester, 'Street address', '500 El Camino Real');
    await enterField(tester, 'Apartment / unit (optional)', 'Apt 4');
    await enterField(tester, 'City', 'Santa Clara');
    await enterField(tester, 'State', 'CA');
    await enterField(tester, 'ZIP code', '95053');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('500 El Camino Real, Apt 4\nSanta Clara, CA 95053'),
        findsOneWidget);
  });

  testWidgets('notification switch is saved to the profile', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('Bill reminders'));
    await tester.pumpAndSettle();

    expect(setup.backend.users[setup.adaUid]!.notifications.billReminders,
        isFalse);
  });

  testWidgets('choose dark theme', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(setup.backend.users[setup.adaUid]!.themeMode, ThemeMode.dark);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
  });

  testWidgets('change password with a new and confirmed password',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    // The two passwords must match.
    await enterField(tester, 'New password', 'newpass1');
    await enterField(tester, 'Confirm new password', 'different');
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);

    await enterField(tester, 'Confirm new password', 'newpass1');
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();

    expect(find.text('Password updated'), findsOneWidget);
    expect(setup.backend.accounts['ada@example.com']!.password, 'newpass1');
  });

  testWidgets('change password asks for the current one after an old login',
      (tester) async {
    final setup = householdWithAda();
    setup.backend.requireRecentLogin = true;
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    await enterField(tester, 'New password', 'newpass1');
    await enterField(tester, 'Confirm new password', 'newpass1');
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();

    expect(find.text('Current password'), findsOneWidget);
    await enterField(tester, 'Current password', 'wrong');
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();
    expect(find.text('Your current password is incorrect.'), findsOneWidget);

    await enterField(tester, 'Current password', 'secret1');
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();
    expect(find.text('Password updated'), findsOneWidget);
    expect(setup.backend.accounts['ada@example.com']!.password, 'newpass1');
  });

  testWidgets('log out from Settings returns to login', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log Out'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(setup.backend.currentUid, isNull);
  });
}
