import 'package:flutter/material.dart';

import '../../../shared/services/auth_service.dart';
import '../../auth/screens/login_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _logOut(BuildContext context) async {
    await AuthService.instance.logOut();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('HomeSync'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => _logOut(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(user == null ? 'Welcome!' : 'Welcome, ${user.firstName}!',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          const Text('A little more harmony at home. '
              'These sections are placeholders while we build the app.'),
          const SizedBox(height: 24),
          for (final section in const [
            'Household setup',
            'Weekly calendar',
            'Chores',
            'Bills and expenses',
            'Shopping list',
            'Receipts',
          ])
            Card(
                child: ListTile(
                    title: Text(section),
                    subtitle: const Text('Coming in a future step'))),
        ],
      ),
    );
  }
}
