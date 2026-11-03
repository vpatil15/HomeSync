import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/snack.dart';
import '../models/household.dart';

/// Edit the household's name and address.
class HouseholdDetailsScreen extends StatefulWidget {
  const HouseholdDetailsScreen({super.key});

  @override
  State<HouseholdDetailsScreen> createState() => _HouseholdDetailsScreenState();
}

class _HouseholdDetailsScreenState extends State<HouseholdDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Household _household = AppScope.readSession(context).household!;
  late final _name = TextEditingController(text: _household.name);
  late final _street = TextEditingController(text: _household.address.street);
  late final _unit = TextEditingController(text: _household.address.unit);
  late final _city = TextEditingController(text: _household.address.city);
  late final _state = TextEditingController(text: _household.address.state);
  late final _postalCode =
      TextEditingController(text: _household.address.postalCode);
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _street,
      _unit,
      _city,
      _state,
      _postalCode
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final households = AppScope.services(context).households;
    setState(() => _saving = true);
    try {
      await households.updateHousehold(_household.copyWith(
        name: _name.text.trim(),
        address: HouseholdAddress(
          street: _street.text.trim(),
          unit: _unit.text.trim(),
          city: _city.text.trim(),
          state: _state.text.trim(),
          postalCode: _postalCode.text.trim(),
        ),
      ));
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, 'Household details saved');
    } on Exception {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Could not save. Please try again.');
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    IconData? icon,
    String? hint,
    bool required = false,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: required
          ? (value) => value == null || value.trim().isEmpty
              ? 'Please enter the ${label.toLowerCase()}'
              : null
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final members = AppScope.session(context).members;
    final living = members.where((member) => !member.isInvited).length;
    final invited = members.length - living;

    return Scaffold(
      appBar: AppBar(title: const Text('Household Details')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _field(_name, 'Household name',
                  icon: Icons.home_outlined, required: true),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(
                      '$living ${living == 1 ? 'person lives' : 'people live'} here'),
                  subtitle: invited == 0
                      ? null
                      : Text('$invited invited, not joined yet'),
                ),
              ),
              const SizedBox(height: 24),
              Text('Address', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              _field(_street, 'Street address',
                  icon: Icons.location_on_outlined,
                  hint: 'House number and street'),
              const SizedBox(height: 12),
              _field(_unit, 'Apartment / unit (optional)',
                  icon: Icons.apartment_outlined),
              const SizedBox(height: 12),
              _field(_city, 'City'),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _field(_state, 'State')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(_postalCode, 'ZIP code',
                        keyboardType: TextInputType.number),
                  ),
                ],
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
