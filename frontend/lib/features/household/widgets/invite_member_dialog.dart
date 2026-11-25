import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/email.dart';
import '../../auth/validators.dart';
import '../data/household_repository.dart';
import 'invite_actions.dart';

/// Asks for a name and email and invites that person to the household.
/// Returns the new member's id (their email), or null if cancelled.
/// Used from Settings and from the collaborator picker in Create Task.
Future<String?> showInviteMemberDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _InviteMemberDialog(),
  );
}

class _InviteMemberDialog extends StatefulWidget {
  const _InviteMemberDialog();

  @override
  State<_InviteMemberDialog> createState() => _InviteMemberDialogState();
}

class _InviteMemberDialogState extends State<_InviteMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final error = Validators.email(value);
    if (error != null) return error;
    final email = normalizeEmail(value!);
    final session = AppScope.readSession(context);
    if (email == session.currentMemberId) return "That's your own email";
    if (session.memberById(email) != null) {
      return 'Already in the household or invited';
    }
    return null;
  }

  Future<void> _invite() async {
    if (!_formKey.currentState!.validate()) return;
    final session = AppScope.readSession(context);
    final services = AppScope.services(context);
    final householdId = session.household!.id;
    final email = normalizeEmail(_emailController.text);
    setState(() => _sending = true);
    try {
      await services.households.inviteMember(
        household: session.household!,
        name: _nameController.text,
        email: _emailController.text,
        invitedBy: session.profile!,
      );
      // The email is sent in the background; the Members screen shows
      // whether it went out.
      unawaited(
          emailInvite(services, householdId: householdId, memberId: email));
      if (!mounted) return;
      Navigator.of(context).pop(email);
    } on HouseholdException catch (e) {
      _showError(e.message);
    } on Exception {
      _showError('Could not send the invite. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Invite someone'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('They can join after signing up with this email.'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              validator: (value) => Validators.required(value, 'their name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _invite(),
              decoration: const InputDecoration(
                labelText: 'Email ID',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
              validator: _validateEmail,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _sending ? null : _invite,
          child: const Text('Send Invite'),
        ),
      ],
    );
  }
}
