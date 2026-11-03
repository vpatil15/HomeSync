import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/session.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../household/screens/household_setup_screen.dart';
import 'login_screen.dart';

/// Shows the right first screen: login, household setup, or the app.
/// It switches automatically when someone logs in, logs out, or joins a
/// household, so screens never need to navigate there themselves.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    switch (AppScope.session(context).status) {
      case SessionStatus.loading:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case SessionStatus.signedOut:
        return const LoginScreen();
      case SessionStatus.needsHousehold:
        return const HouseholdSetupScreen();
      case SessionStatus.ready:
        return const DashboardScreen();
    }
  }
}
