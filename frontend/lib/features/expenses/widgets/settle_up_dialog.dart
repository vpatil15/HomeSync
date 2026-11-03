import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/snack.dart';
import '../logic/finance_rules.dart';

/// Records that I paid [otherId] back, or that they paid me, depending on
/// who owes whom. [balanceCents] is what they owe me (negative: I owe them).
Future<void> showSettleUpDialog(
  BuildContext context, {
  required String otherId,
  required int balanceCents,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        _SettleUpDialog(otherId: otherId, balanceCents: balanceCents),
  );
}

class _SettleUpDialog extends StatefulWidget {
  const _SettleUpDialog({required this.otherId, required this.balanceCents});

  final String otherId;
  final int balanceCents;

  @override
  State<_SettleUpDialog> createState() => _SettleUpDialogState();
}

class _SettleUpDialogState extends State<_SettleUpDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController =
      TextEditingController(text: centsToInput(widget.balanceCents.abs()));
  bool _saving = false;

  bool get _iOwe => widget.balanceCents < 0;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final session = AppScope.readSession(context);
    final repository = AppScope.services(context).finances;
    final me = session.currentMemberId;
    final name = session.memberName(widget.otherId);
    setState(() => _saving = true);
    try {
      final payment = FinanceRules.createPayment(
        fromId: _iOwe ? me : widget.otherId,
        toId: _iOwe ? widget.otherId : me,
        amountCents: parseCents(_amountController.text)!,
        recordedById: me,
      );
      await repository.addPayment(session.household!.id, payment);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(
          context,
          _iOwe
              ? 'Recorded: you paid $name ${formatCents(payment.amountCents)}'
              : 'Recorded: $name paid you ${formatCents(payment.amountCents)}');
    } on FinanceException catch (e) {
      _showError(e.message);
    } on Exception {
      _showError('Could not save. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final name = AppScope.readSession(context).memberName(widget.otherId);
    return AlertDialog(
      title: Text(_iOwe ? 'Pay $name back' : '$name paid you'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_iOwe
                ? 'You owe $name ${formatCents(-widget.balanceCents)}.'
                : '$name owes you ${formatCents(widget.balanceCents)}.'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount paid',
                prefixText: '\$ ',
                border: OutlineInputBorder(),
              ),
              validator: validateAmount,
            ),
            const SizedBox(height: 12),
            Text(
              'This only keeps track of the payment. Pay each other with '
              'cash or your usual payment app.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Record Payment'),
        ),
      ],
    );
  }
}
