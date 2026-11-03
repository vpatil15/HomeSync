import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/app.dart';
import 'package:homesync/features/household/models/household_member.dart';

import 'fakes/fake_backend.dart';

/// Starts the whole app on a tall screen, so every field and button is
/// visible without scrolling.
Future<void> pumpApp(WidgetTester tester, FakeBackend backend) async {
  tester.view.physicalSize = const Size(1080, 5400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(HomeSyncApp(services: backend.services));
  await tester.pumpAndSettle();
}

/// Ada is logged in and owns "Test Home". Alex has joined; Priya is invited.
({FakeBackend backend, String householdId, String adaUid}) householdWithAda() {
  final backend = FakeBackend();
  final adaUid = backend.addUser(firstName: 'Ada', email: 'ada@example.com');
  final householdId = backend.addHousehold(adaUid);
  backend.addMember(householdId, name: 'Alex', email: 'alex@example.com');
  backend.addMember(householdId,
      name: 'Priya', email: 'priya@example.com', status: MemberStatus.invited);
  backend.logIn(adaUid);
  return (backend: backend, householdId: householdId, adaUid: adaUid);
}

/// Opens a tab from the bottom navigation bar.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  ));
  await tester.pumpAndSettle();
}

Future<void> enterField(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextFormField, label), text);
}
