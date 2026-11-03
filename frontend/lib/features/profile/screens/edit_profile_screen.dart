import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/snack.dart';
import '../../auth/validators.dart';
import '../models/user_profile.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final UserProfile _profile = AppScope.readSession(context).profile!;
  late final _firstName = TextEditingController(text: _profile.firstName);
  late final _lastName = TextEditingController(text: _profile.lastName);
  late final _dateOfBirthText = TextEditingController(
    text: MaterialLocalizations.of(context)
        .formatMediumDate(_profile.dateOfBirth),
  );
  late DateTime _dateOfBirth = _profile.dateOfBirth;
  bool _saving = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _dateOfBirthText.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Select date of birth',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateOfBirth = picked;
      _dateOfBirthText.text =
          MaterialLocalizations.of(context).formatMediumDate(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final users = AppScope.services(context).users;
    setState(() => _saving = true);
    try {
      await users.updateProfile(_profile.copyWith(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        dateOfBirth: _dateOfBirth,
      ));
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, 'Profile saved');
    } on Exception {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Could not save. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _firstName,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'First Name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => Validators.required(value, 'first name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lastName,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Last Name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => Validators.required(value, 'last name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _profile.email,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Email ID',
                  helperText:
                      'Your email is used to log in and cannot be changed',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dateOfBirthText,
                readOnly: true,
                onTap: _pickDateOfBirth,
                decoration: const InputDecoration(
                  labelText: 'Date of Birth',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
