import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/snack.dart';
import '../logic/finance_rules.dart';
import '../models/bill.dart';
import '../models/expense.dart';
import '../widgets/finance_labels.dart';
import '../widgets/split_picker.dart';

/// Adds a new bill, or edits [bill] when one is given.
class EditBillScreen extends StatefulWidget {
  const EditBillScreen({super.key, this.bill});

  final Bill? bill;

  @override
  State<EditBillScreen> createState() => _EditBillScreenState();
}

class _EditBillScreenState extends State<EditBillScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Bill? _existing = widget.bill;
  late final _nameController =
      TextEditingController(text: _existing?.name ?? '');
  late final _amountController = TextEditingController(
      text: _existing == null ? '' : centsToInput(_existing.amountCents));
  late final _notesController =
      TextEditingController(text: _existing?.notes ?? '');
  late final _dueDateController = TextEditingController(
      text: _dueDate == null
          ? ''
          : MaterialLocalizations.of(context).formatMediumDate(_dueDate!));

  late DateTime? _dueDate = _existing?.dueDate;
  late BillRepeat _repeat = _existing?.repeat ?? BillRepeat.monthly;
  late ExpenseCategory _category =
      _existing?.category ?? ExpenseCategory.utilities;
  late List<String> _splitIds = _existing?.splitBetweenIds ??
      AppScope.readSession(context).members.map((m) => m.id).toList();
  bool _showSplitError = false;
  bool _saving = false;

  bool get _isEditing => _existing != null;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2),
      helpText: 'Select due date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = picked;
      _dueDateController.text =
          MaterialLocalizations.of(context).formatMediumDate(picked);
    });
  }

  Future<void> _save() async {
    final formValid = _formKey.currentState!.validate();
    setState(() => _showSplitError = _splitIds.isEmpty);
    if (!formValid || _splitIds.isEmpty) return;

    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    setState(() => _saving = true);
    try {
      final bill = FinanceRules.createBill(
        name: _nameController.text,
        amountCents: parseCents(_amountController.text)!,
        dueDate: _dueDate!,
        repeat: _repeat,
        category: _category,
        splitBetweenIds: _splitIds,
        notes: _notesController.text,
      );
      final existing = _existing;
      if (existing == null) {
        await repository.addBill(householdId, bill);
      } else {
        await repository.updateBill(
          householdId,
          bill.copyWith(
            id: existing.id,
            isPaid: existing.isPaid,
            lastPaidAt: existing.lastPaidAt,
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, _isEditing ? 'Bill updated' : 'Bill added');
    } on FinanceException catch (e) {
      _showError(e.message);
    } on Exception {
      _showError('Could not save the bill. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = parseCents(_amountController.text);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Bill' : 'Add Bill')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Bill Name',
                  hintText: 'e.g. Rent, Wi-Fi, Electricity',
                  prefixIcon: Icon(Icons.edit_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a bill name'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '\$ ',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                validator: validateAmount,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dueDateController,
                readOnly: true,
                onTap: _pickDueDate,
                decoration: const InputDecoration(
                  labelText: 'Due Date',
                  prefixIcon: Icon(Icons.event_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (_) =>
                    _dueDate == null ? 'Please select a due date' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<BillRepeat>(
                isExpanded: true,
                initialValue: _repeat,
                decoration: const InputDecoration(
                  labelText: 'Repeat',
                  prefixIcon: Icon(Icons.repeat),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final repeat in BillRepeat.values)
                    DropdownMenuItem(value: repeat, child: Text(repeat.label)),
                ],
                onChanged: (value) => setState(() => _repeat = value!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ExpenseCategory>(
                isExpanded: true,
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(categoryIcon(_category)),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final category in ExpenseCategory.values)
                    DropdownMenuItem(
                        value: category, child: Text(category.label)),
                ],
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: 24),
              Text('Split equally between', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SplitPicker(
                selectedIds: _splitIds,
                onChanged: (ids) => setState(() {
                  _splitIds = ids;
                  _showSplitError = false;
                }),
              ),
              if (_splitIds.isNotEmpty && amount != null && amount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                      '${formatCents(FinanceRules.splitEqually(amount, _splitIds).values.first)} each'),
                ),
              if (_showSplitError)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 12),
                  child: Text('Please choose at least one person',
                      style: TextStyle(
                          color: theme.colorScheme.error, fontSize: 12)),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g. Account number, how to pay',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                child: Text(_isEditing ? 'Save Changes' : 'Add Bill'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
