import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';

/// Whether anyone other than me has joined my household.
bool othersLiveHere(Session session) => session.members
    .any((m) => !m.isInvited && m.id != session.currentMemberId);

/// Asks the owner to confirm, then deletes the household and everything in
/// it. Afterwards the app shows the setup screen.
Future<void> deleteHouseholdFlow(BuildContext context) async {
  final session = AppScope.readSession(context);
  final households = AppScope.services(context).households;
  final household = session.household!;
  final confirmed = await showConfirmDialog(
    context,
    title: 'Delete ${household.name}?',
    message: othersLiveHere(session)
        ? 'This deletes all chores, expenses, bills, shopping items and '
            'messages for everyone. The other members will be removed. This '
            'cannot be undone.'
        : 'This deletes all its chores, expenses, bills, shopping items and '
            'messages. This cannot be undone.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await households.deleteHousehold(
        householdId: household.id, owner: session.profile!);
    messenger.showSnackBar(
        SnackBar(content: Text('${household.name} was deleted')));
  } on Exception {
    if (context.mounted) showSnack(context, 'Could not delete. Try again.');
  }
}

/// Moves the person to a new household of their own.
/// - A member leaves the current household.
/// - An owner who lives alone deletes the current household (so no empty
///   households are left behind).
/// - An owner with housemates must delete the household or ask them to
///   leave first.
Future<void> createHouseholdFlow(BuildContext context) async {
  final session = AppScope.readSession(context);
  final households = AppScope.services(context).households;
  final current = session.household!;

  if (session.isOwner && othersLiveHere(session)) {
    await _explain(
      context,
      'You own ${current.name}',
      'Other people live in your household, so you cannot leave it. You can '
          'delete it for everyone in Settings, or ask the others to leave '
          'first.',
    );
    return;
  }

  final name = await _askName(context, session);
  if (name == null || !context.mounted) return;

  final confirmed = await showConfirmDialog(
    context,
    title: 'Create $name?',
    message: session.isOwner
        ? '${current.name} and all its chores, expenses, shopping items and '
            'messages will be deleted.'
        : "You'll leave ${current.name} and lose access to its chores, "
            'finances, shopping list and messages.',
    confirmLabel: 'Create',
    destructive: session.isOwner,
  );
  if (!confirmed || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final profile = session.profile!;
  try {
    if (session.isOwner) {
      await households.deleteHousehold(householdId: current.id, owner: profile);
      await households.createHousehold(name: name, owner: profile);
    } else {
      await households.createHousehold(
          name: name, owner: profile, leaveHouseholdId: current.id);
    }
    messenger.showSnackBar(SnackBar(content: Text('Welcome to $name!')));
  } on Exception {
    if (context.mounted) showSnack(context, 'Could not create it. Try again.');
  }
}

Future<void> _explain(BuildContext context, String title, String message) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

Future<String?> _askName(BuildContext context, Session session) {
  return showDialog<String>(
    context: context,
    builder: (_) =>
        _NameDialog(initialName: "${session.profile!.firstName}'s Home"),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initialName});

  final String initialName;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New household'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onFieldSubmitted: (_) => _submit(),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Next')),
      ],
    );
  }
}
