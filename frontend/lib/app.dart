import 'package:flutter/material.dart';

import 'core/app_scope.dart';
import 'core/app_services.dart';
import 'core/session.dart';
import 'features/auth/screens/auth_gate.dart';
import 'features/notifications/logic/push_sync.dart';
import 'features/notifications/logic/reminder_sync.dart';
import 'features/splash/splash_screen.dart';

class HomeSyncApp extends StatefulWidget {
  const HomeSyncApp({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeSyncApp> createState() => _HomeSyncAppState();
}

class _HomeSyncAppState extends State<HomeSyncApp> {
  late final Session _session = Session(widget.services);
  late final ReminderSync _reminders =
      ReminderSync(_session, widget.services.reminders);
  late final PushSync _push = PushSync(_session, widget.services.push);

  @override
  void initState() {
    super.initState();
    _reminders; // Starts keeping reminders up to date.
    _push; // Signs this phone up for household notifications.
  }

  @override
  void dispose() {
    _reminders.dispose();
    _push.dispose();
    _session.dispose();
    super.dispose();
  }

  ThemeData _theme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: brightness,
      ),
      useMaterial3: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      appServices: widget.services,
      session: _session,
      // Rebuilds when the person changes the theme in Settings.
      child: ListenableBuilder(
        listenable: _session,
        builder: (context, _) => MaterialApp(
          title: 'HomeSync',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: _session.profile?.themeMode ?? ThemeMode.system,
          home: const _StartUp(),
        ),
      ),
    );
  }
}

/// The animated splash, then the app. The account and household load in the
/// background while the splash plays.
class _StartUp extends StatefulWidget {
  const _StartUp();

  @override
  State<_StartUp> createState() => _StartUpState();
}

class _StartUpState extends State<_StartUp> {
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOut,
      // The app fades in over the splash.
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      layoutBuilder: (current, previous) => Stack(
        children: [...previous, if (current != null) current],
      ),
      child: _splashDone
          ? const AuthGate()
          : SplashScreen(
              onFinished: () {
                if (mounted) setState(() => _splashDone = true);
              },
            ),
    );
  }
}
