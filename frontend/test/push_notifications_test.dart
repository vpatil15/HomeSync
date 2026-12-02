import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('this phone signs up for notifications after logging in',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    expect(setup.backend.push.registered, [setup.adaUid]);
  });

  testWidgets('logging out stops this phone getting notifications',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log Out'));
    await tester.pumpAndSettle();
    expect(setup.backend.push.unregistered, [setup.adaUid]);
  });
}
