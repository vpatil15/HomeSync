import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('Free members see Finances locked until Premium is turned on',
      (tester) async {
    final setup = householdWithAda();
    final backend = setup.backend;
    backend.users[setup.adaUid] =
        backend.users[setup.adaUid]!.copyWith(isPremium: false);
    await pumpApp(tester, backend);

    // Finances is blurred behind the offer.
    await openTab(tester, 'Finances');
    expect(find.text('Get the Subscription'), findsOneWidget);
    expect(find.textContaining(r'$5 USD / month'), findsWidgets);

    // The calendar is locked too.
    await tester.tap(find.byTooltip('My calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Task Calendar is part of HomeSync Premium.'),
        findsOneWidget);

    // "See Premium" opens the Subscription screen; turn Premium on.
    await tester.tap(find.text('See Premium').last);
    await tester.pumpAndSettle();
    expect(find.text('You are on the Free plan'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(backend.users[setup.adaUid]!.isPremium, isTrue);
    expect(find.text('Your current plan'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Get the Subscription'), findsNothing);
  });

  testWidgets('Settings shows the plan and opens the Subscription screen',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Settings');

    expect(find.text(r'Premium · $5 USD / month'), findsOneWidget);
    await tester.tap(find.text('Subscription').last);
    await tester.pumpAndSettle();

    // Turning Premium off locks the Premium screens again.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(setup.backend.users[setup.adaUid]!.isPremium, isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(r'Free plan · Unlock Premium for $5 USD / month'),
        findsOneWidget);
  });
}
