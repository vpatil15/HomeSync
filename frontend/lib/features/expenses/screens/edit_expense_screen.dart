import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/snack.dart';
import '../logic/finance_rules.dart';
import '../models/expense.dart';
import '../widgets/finance_labels.dart';
import '../widgets/receipt_picker.dart';
import '../widgets/split_picker.dart';

/// Adds a new expense, or edits [expense] when one is given.
class EditExpenseScreen extends StatefulWidget {
  const EditExpenseScreen({super.key, this.expense});

  final Expense? expense;

  @override
  State<EditExpenseScreen> createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Expense? _existing = widget.expense;
  late final _titleController =
      TextEditingController(text: _existing?.title ?? '');
  late final _amountController = TextEditingController(
      text: _existing == null ? '' : centsToInput(_existing.amountCents));
  late final _notesController =
      TextEditingController(text: _existing?.notes ?? '');
  late final _dateController = TextEditingController(
      text: MaterialLocalizations.of(context).formatMediumDate(_date));

  /// One amount field per person, used for custom splits.
  final Map<String, TextEditingController> _shareControllers = {};

  late DateTime _date = _existing?.date ?? DateTime.now();
  late String _paidById =
      _existing?.paidById ?? AppScope.readSession(context).currentMemberId;
  // A new expense is split with everyone by default.
  late List<String> _splitIds = _existing?.splitBetweenIds ??
      AppScope.readSession(context).members.map((m) => m.id).toList();
  late SplitType _splitType = _existing?.splitType ?? SplitType.equal;
  late ExpenseCategory _category =
      _existing?.category ?? ExpenseCategory.groceries;
  final List<Uint8List> _receipts = [];
  bool _showSplitError = false;
  bool _saving = false;

  bool get _isEditing => _existing != null;

  @override
  void initState() {
    super.initState();
    final existing = _existing;
    if (existing != null && existing.splitType == SplitType.custom) {
      existing.shares.forEach((id, cents) {
        _shareControllers[id] =
            TextEditingController(text: centsToInput(cents));
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _dateController.dispose();
    for (final controller in _shareControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _shareController(String id) =>
      _shareControllers.putIfAbsent(id, TextEditingController.new);

  int get _totalCents => parseCents(_amountController.text) ?? 0;

  Map<String, int> get _customShares => {
        for (final id in _splitIds)
          id: parseCents(_shareController(id).text) ?? 0,
      };

  /// For custom splits: how much of the total is not given to anyone yet.
  int get _leftToAssign =>
      _totalCents - _customShares.values.fold(0, (sum, c) => sum + c);

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 2),
      lastDate: today,
      helpText: 'Date of the expense',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _dateController.text =
          MaterialLocalizations.of(context).formatMediumDate(picked);
    });
  }

  Future<void> _addReceipts() async {
    final photos =
        await pickReceiptPhotos(context, alreadyAdded: _receipts.length);
    if (photos.isNotEmpty && mounted) setState(() => _receipts.addAll(photos));
  }

  Future<void> _save() async {
    final formValid = _formKey.currentState!.validate();
    final splitValid = _splitIds.isNotEmpty &&
        (_splitType == SplitType.equal || _leftToAssign == 0);
    setState(() => _showSplitError = !splitValid);
    if (!formValid || !splitValid) return;

    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    setState(() => _saving = true);
    try {
      final expense = FinanceRules.createExpense(
        title: _titleController.text,
        amountCents: _totalCents,
        paidById: _paidById,
        splitType: _splitType,
        splitBetweenIds: _splitIds,
        customShares: _customShares,
        category: _category,
        date: _date,
        notes: _notesController.text,
        billId: _existing?.billId,
      );
      final existing = _existing;
      if (existing == null) {
        await repository.addExpense(householdId, expense, receipts: _receipts);
      } else {
        await repository.updateExpense(
            householdId, expense.copyWith(id: existing.id));
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, _isEditing ? 'Expense updated' : 'Expense added');
    } on FinanceException catch (e) {
      _showError(e.message);
    } on Exception {
      _showError('Could not save the expense. Please try again.');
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
    final session = AppScope.session(context);
    // The payer can be anyone in the household, or a former member when
    // editing an old expense.
    final payerIds = {
      ...session.members.map((m) => m.id),
      _paidById,
    }.toList();

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Expense' : 'Add Expense')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: "e.g. Groceries at Trader Joe's",
                  prefixIcon: Icon(Icons.edit_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a title'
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
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _paidById,
                decoration: const InputDecoration(
                  labelText: 'Paid by',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final id in payerIds)
                    DropdownMenuItem(
                        value: id, child: Text(session.memberName(id))),
                ],
                onChanged: (value) => setState(() => _paidById = value!),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ExpenseCategory>(
                      isExpanded: true,
                      initialValue: _category,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final category in ExpenseCategory.values)
                          DropdownMenuItem(
                            value: category,
                            child: Row(
                              children: [
                                Icon(categoryIcon(category), size: 20),
                                const SizedBox(width: 8),
                                Flexible(child: Text(category.label)),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _category = value!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: _pickDate,
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Split between', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SplitPicker(
                selectedIds: _splitIds,
                onChanged: (ids) => setState(() {
                  _splitIds = ids;
                  _showSplitError = false;
                }),
              ),
              const SizedBox(height: 16),
              SegmentedButton<SplitType>(
                segments: [
                  for (final type in SplitType.values)
                    ButtonSegment(value: type, label: Text(type.label)),
                ],
                selected: {_splitType},
                onSelectionChanged: (selection) =>
                    setState(() => _splitType = selection.first),
              ),
              const SizedBox(height: 12),
              ..._splitDetails(context),
              if (_showSplitError)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 12),
                  child: Text(
                    _splitIds.isEmpty
                        ? 'Please choose at least one person'
                        : 'The amounts must add up to the total',
                    style:
                        TextStyle(color: theme.colorScheme.error, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 16),
                _receiptSection(),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                child: Text(_isEditing ? 'Save Changes' : 'Add Expense'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shows each person's part: worked out for equal splits, typed in for
  /// custom ones.
  List<Widget> _splitDetails(BuildContext context) {
    final session = AppScope.session(context);
    if (_splitIds.isEmpty) return const [];

    if (_splitType == SplitType.equal) {
      if (_totalCents == 0) return const [];
      final shares = FinanceRules.splitEqually(_totalCents, _splitIds);
      final each = shares.values.first;
      final exact = shares.values.every((share) => share == each);
      return [
        Text(
          exact
              ? '${formatCents(each)} each'
              : 'About ${formatCents(each)} each (extra cents go to the '
                  'first people)',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ];
    }

    final left = _leftToAssign;
    return [
      for (final id in _splitIds)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: Text(session.memberName(id))),
              SizedBox(
                width: 130,
                child: TextFormField(
                  controller: _shareController(id),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Share of ${session.memberName(id)}',
                    floatingLabelBehavior: FloatingLabelBehavior.never,
                    hintText: '0.00',
                    prefixText: '\$ ',
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => value != null &&
                          value.trim().isNotEmpty &&
                          parseCents(value) == null
                      ? 'Invalid'
                      : null,
                  onChanged: (_) => setState(() => _showSplitError = false),
                ),
              ),
            ],
          ),
        ),
      Text(
        left == 0
            ? 'Everything is assigned'
            : left > 0
                ? '${formatCents(left)} left to assign'
                : '${formatCents(-left)} too much',
        style: TextStyle(
          color: left == 0
              ? Colors.green.shade700
              : Theme.of(context).colorScheme.error,
        ),
      ),
    ];
  }

  Widget _receiptSection() {
    final addButton = OutlinedButton.icon(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      icon: const Icon(Icons.add_a_photo_outlined),
      label: Text(_receipts.isEmpty
          ? 'Add receipt photos (optional)'
          : 'Add more photos'),
      onPressed: _addReceipts,
    );
    if (_receipts.isEmpty) return addButton;

    final count = _receipts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(count == 1 ? '1 receipt photo' : '$count receipt photos',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: count,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) => ReceiptThumbnail(
              photo: _receipts[index],
              onTap: () => showReceiptsFullScreen(context, _receipts,
                  initialIndex: index),
              onRemove: () => setState(() => _receipts.removeAt(index)),
            ),
          ),
        ),
        if (count < maxReceiptPhotos) ...[
          const SizedBox(height: 8),
          addButton,
        ],
      ],
    );
  }
}
