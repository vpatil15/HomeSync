import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../models/household_member.dart';
import 'household_actions.dart';

/// An invitation to another household, for someone who already has one.
/// Joining switches them over to the new household.
class PendingInviteCard extends StatefulWidget {
  const PendingInviteCard({super.key, required this.invite});

  final PendingInvite invite;

  @override
  State<PendingInviteCard> createState() => _PendingInviteCardState();
}

class _PendingInviteCardState extends State<PendingInviteCard> {
  bool _busy = false;

  Future<void> _join() async {
    final session = AppScope.readSession(context);
    final households = AppScope.services(context).households;
    final current = session.household!;
    final invite = widget.invite;

    // Matches the rules: the owner cannot leave while others live there.
    if (session.isOwner && othersLiveHere(session)) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('You own ${current.name}'),
          content: const Text(
              'Other people live in your household, so you cannot leave it '
              'yet. Ask them to leave, or remove them in Members, then try '
              'again.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showConfirmDialog(
      context,
      title: 'Join ${invite.householdName}?',
      message: session.isOwner
          ? '${current.name} and all its chores, expenses, shopping items '
              'and messages will be deleted.'
          : "You'll leave ${current.name} and lose access to its chores, "
              'finances, shopping list and messages.',
      confirmLabel: 'Join',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final profile = session.profile!;
      if (session.isOwner) {
        // An owner who lives alone: delete the old household instead of
        // leaving an empty one behind.
        await households.deleteHousehold(
            householdId: current.id, owner: profile);
        await households.acceptInvite(
            householdId: invite.householdId, profile: profile);
      } else {
        await households.acceptInvite(
            householdId: invite.householdId,
            profile: profile,
            leaveHouseholdId: current.id);
      }
      if (mounted) showSnack(context, 'Welcome to ${invite.householdName}!');
    } on Exception {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, 'Could not join. Please try again.');
    }
  }

  Future<void> _decline() async {
    final session = AppScope.readSession(context);
    setState(() => _busy = true);
    try {
      await AppScope.services(context).households.declineInvite(
            householdId: widget.invite.householdId,
            email: session.profile!.email,
          );
    } on Exception {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, 'Could not decline. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final invite = widget.invite;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.mail_outline,
                    color: theme.colorScheme.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${invite.invitedByName} invited you to join '
                    '${invite.householdName}',
                    style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _busy ? null : _decline,
                  child: const Text('Decline'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _busy ? null : _join,
                  child: const Text('Join'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
