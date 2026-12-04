import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/app.dart';
import 'package:homesync/features/splash/splash_screen.dart';

import 'fakes/fake_backend.dart';

void main() {
  testWidgets('the splash plays, then the app opens', (tester) async {
    await tester.pumpWidget(HomeSyncApp(services: FakeBackend().services));

    expect(find.byType(SplashScreen), findsOneWidget);

    // Halfway through, the name is rising in.
    await tester.pump(SplashScreen.duration * 0.5);
    expect(find.byType(SplashScreen), findsOneWidget);

    // Once it ends, the app (here, the login screen) takes over.
    await tester.pump(SplashScreen.duration * 0.5);
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('Your home, in sync.'), findsNothing);
  });

  testWidgets('the splash is skipped when animations are turned off',
      (tester) async {
    var finished = false;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: MaterialApp(
        home: SplashScreen(onFinished: () => finished = true),
      ),
    ));
    await tester.pump();
    expect(finished, isTrue);
  });
}
