import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/snack.dart';
import '../models/household_member.dart';

/// Shown after login to people who are not in a household yet. They can
/// accept an invitation or create a new household.
class HouseholdSetupScreen extends StatefulWidget {
  const HouseholdSetupScreen({super.key});

  @override
  State<HouseholdSetupScreen> createState() => _HouseholdSetupScreenState();
}

class _HouseholdSetupScreenState extends State<HouseholdSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: "${AppScope.readSession(context).profile!.firstName}'s Home",
  );
  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Runs a household action. AuthGate opens the app once it succeeds.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on Exception {
      if (mounted)
        showSnack(context, 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _create() {
    if (!_formKey.currentState!.validate()) return;
    final households = AppScope.services(context).households;
    final profile = AppScope.readSession(context).profile!;
    _run(() => households.createHousehold(
          name: _nameController.text,
          owner: profile,
        ));
  }

  void _accept(PendingInvite invite) {
    final households = AppScope.services(context).households;
    final profile = AppScope.readSession(context).profile!;
    _run(() => invite.alreadyJoined
        ? households.rejoinHousehold(
            householdId: invite.householdId,
            profile: profile,
          )
        : households.acceptInvite(
            householdId: invite.householdId,
            profile: profile,
          ));
  }

  void _decline(PendingInvite invite) {
    final households = AppScope.services(context).households;
    final email = AppScope.readSession(context).profile!.email;
    _run(() => households.declineInvite(
          householdId: invite.householdId,
          email: email,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);
    final profile = session.profile!;

    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome, ${profile.firstName}!'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final services = AppScope.services(context);
              final uid = AppScope.readSession(context).userId;
              if (uid != null) await services.push.unregister(uid);
              await services.auth.logOut();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text("Let's set up your home",
                style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Join a household you were invited to, or create a new '
                'one and invite the people you live with.'),
            const SizedBox(height: 16),
            // Invitations are matched by email, so show which one is used.
            Card(
              child: ListTile(
                leading: const Icon(Icons.mail_outline),
                title: Text('Logged in as ${profile.email}'),
                subtitle: Text(session.invites.isEmpty
                    ? 'No invitations for this email yet. If someone invited '
                        'you, ask them to check they used this exact address.'
                    : 'Your households and invitations are below.'),
              ),
            ),
            if (session.invites.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Your households and invitations',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final invite in session.invites)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(invite.householdName,
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(invite.alreadyJoined
                            ? "You're already a member of this household."
                            : '${invite.invitedByName} invited you to join.'),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!invite.alreadyJoined) ...[
                              TextButton(
                                onPressed:
                                    _busy ? null : () => _decline(invite),
                                child: const Text('Decline'),
                              ),
                              const SizedBox(width: 8),
                            ],
                            FilledButton(
                              onPressed: _busy ? null : () => _accept(invite),
                              child: Text(
                                  invite.alreadyJoined ? 'Rejoin' : 'Join'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 32),
            Text('Create a new household', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Household name',
                  prefixIcon: Icon(Icons.home_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a name'
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _create,
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
              child: const Text('Create Household'),
            ),
          ],
        ),
      ),
    );
  }
}
