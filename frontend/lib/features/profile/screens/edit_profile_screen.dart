import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/photo_picker.dart';
import '../../../shared/widgets/snack.dart';
import '../../auth/validators.dart';
import '../models/user_profile.dart';
import '../widgets/member_avatar.dart';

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
  late final _photo = _profile.householdId == null
      ? null
      : AppScope.services(context)
          .users
          .watchPhoto(_profile.householdId!, _profile.uid);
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

  /// The picture is saved right away, separately from the Save button.
  Future<void> _changePhoto() async {
    final users = AppScope.services(context).users;
    final householdId = _profile.householdId!;
    final photo = await pickPhoto(context,
        title: 'Profile picture', maxSize: 512);
    if (photo == null || !mounted) return;
    try {
      await users.savePhoto(householdId, _profile.uid, photo);
      if (mounted) showSnack(context, 'Profile picture updated');
    } on Exception {
      if (mounted) showSnack(context, 'Could not save the picture. Try again.');
    }
  }

  Future<void> _removePhoto() async {
    final users = AppScope.services(context).users;
    try {
      await users.deletePhoto(_profile.householdId!, _profile.uid);
      if (mounted) showSnack(context, 'Profile picture removed');
    } on Exception {
      if (mounted) showSnack(context, 'Could not remove it. Try again.');
    }
  }

  Widget _buildPhoto() {
    final householdId = _profile.householdId;
    // People choose a picture after they have joined a household, because
    // the picture is shared with that household.
    if (householdId == null) return const SizedBox.shrink();
    return Column(
      children: [
        Stack(
          children: [
            MemberAvatar(
              householdId: householdId,
              uid: _profile.uid,
              radius: 52,
              fallback: Text(_profile.initials,
                  style: Theme.of(context).textTheme.headlineMedium),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: IconButton.filled(
                tooltip: 'Change profile picture',
                icon: const Icon(Icons.photo_camera_outlined, size: 20),
                onPressed: _changePhoto,
              ),
            ),
          ],
        ),
        StreamBuilder(
          stream: _photo,
          builder: (context, snapshot) => snapshot.data == null
              ? const SizedBox(height: 16)
              : TextButton(
                  onPressed: _removePhoto,
                  child: const Text('Remove picture'),
                ),
        ),
        const SizedBox(height: 8),
      ],
    );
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
              Center(child: _buildPhoto()),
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
