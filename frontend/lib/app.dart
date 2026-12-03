import 'package:flutter/material.dart';

import 'core/app_scope.dart';
import 'core/app_services.dart';
import 'core/session.dart';
import 'features/auth/screens/auth_gate.dart';
import 'features/notifications/logic/reminder_sync.dart';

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

  @override
  void initState() {
    super.initState();
    _reminders; // Starts keeping reminders up to date.
  }

  @override
  void dispose() {
    _reminders.dispose();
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
          home: const AuthGate(),
        ),
      ),
    );
  }
}
