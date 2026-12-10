import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/validators.dart';

/// Asks for a new password (twice) and saves it to the account.
/// Returns true when the password was changed.
Future<bool> showChangePasswordDialog(BuildContext context) async {
  final changed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const ChangePasswordDialog(),
  );
  return changed ?? false;
}

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  final _currentController = TextEditingController();

  bool _hidePasswords = true;
  bool _saving = false;

  /// Firebase asks for the current password when the person logged in a
  /// while ago. Only then is the extra field shown.
  bool _needsCurrent = false;
  String? _error;

  @override
  void dispose() {
    _newController.dispose();
    _confirmController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AppScope.services(context).auth.changePassword(
            newPassword: _newController.text,
            currentPassword: _needsCurrent ? _currentController.text : null,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on RecentLoginRequired {
      setState(() {
        _saving = false;
        _needsCurrent = true;
        _error = 'For your security, please also enter your current password.';
      });
    } on AuthException catch (e) {
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  InputDecoration _decoration(String label, {String? helper}) =>
      InputDecoration(
        labelText: label,
        helperText: helper,
        prefixIcon: const Icon(Icons.lock_outline),
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          tooltip: _hidePasswords ? 'Show passwords' : 'Hide passwords',
          icon: Icon(_hidePasswords
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _hidePasswords = !_hidePasswords),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Change password'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _newController,
                obscureText: _hidePasswords,
                textInputAction: TextInputAction.next,
                decoration: _decoration('New password',
                    helper: 'At least 6 characters'),
                validator: Validators.password,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmController,
                obscureText: _hidePasswords,
                textInputAction: _needsCurrent
                    ? TextInputAction.next
                    : TextInputAction.done,
                onFieldSubmitted: (_) => _needsCurrent ? null : _save(),
                decoration: _decoration('Confirm new password'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your new password';
                  }
                  if (value != _newController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              if (_needsCurrent) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _currentController,
                  obscureText: _hidePasswords,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: _decoration('Current password'),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Please enter your current password'
                      : null,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: scheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Update Password'),
        ),
      ],
    );
  }
}
