import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../logic/finance_rules.dart';
import '../models/bill.dart';
import '../widgets/finance_labels.dart';
import 'edit_bill_screen.dart';

class BillDetailScreen extends StatelessWidget {
  const BillDetailScreen({super.key, required this.billId});

  final String billId;

  @override
  Widget build(BuildContext context) {
    final bill = AppScope.session(context).billById(billId);
    if (bill == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This bill no longer exists.')),
      );
    }
    return _BillDetail(bill: bill);
  }
}

class _BillDetail extends StatelessWidget {
  const _BillDetail({required this.bill});

  final Bill bill;

  /// Asks who paid, then adds the expense and moves the bill on.
  Future<void> _markPaid(BuildContext context) async {
    final session = AppScope.readSession(context);
    final me = session.currentMemberId;
    final payerIds = [
      me,
      ...session.members.map((m) => m.id).where((id) => id != me),
    ];
    final paidById = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Who paid this bill?'),
        children: [
          for (final id in payerIds)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(id),
              child: Text(session.memberName(id)),
            ),
        ],
      ),
    );
    if (paidById == null || !context.mounted) return;

    final repository = AppScope.services(context).finances;
    try {
      final result = FinanceRules.payBill(bill, paidById: paidById);
      await repository.payBill(
          session.household!.id, result.bill, result.expense);
      if (!context.mounted) return;
      showSnack(
          context,
          bill.isRepeating
              ? 'Paid. Next due ${friendlyDate(context, result.bill.dueDate)}.'
              : 'Bill paid and added to expenses');
    } on FinanceException catch (e) {
      showSnack(context, e.message);
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Could not save. Please try again.');
      }
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete bill?',
      message: '"${bill.name}" will be removed for everyone. Expenses from '
          'past payments stay.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    final navigator = Navigator.of(context);
    try {
      await repository.deleteBill(householdId, bill.id);
      navigator.pop();
      if (context.mounted) showSnack(context, 'Bill deleted');
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Could not delete. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final session = AppScope.session(context);
    final shares =
        FinanceRules.splitEqually(bill.amountCents, bill.splitBetweenIds);
    final color = billStatusColor(context, bill);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EditBillScreen(bill: bill),
            )),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(bill.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(formatCents(bill.amountCents),
                style: theme.textTheme.displaySmall),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withAlpha(90)),
              ),
              child: Text(billStatusLabel(context, bill),
                  style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: Text(bill.isPaid ? 'Was due' : 'Due'),
                    subtitle: Text(localizations.formatFullDate(bill.dueDate)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.repeat),
                    title: const Text('Repeats'),
                    subtitle: Text(bill.repeat.label),
                  ),
                  ListTile(
                    leading: Icon(categoryIcon(bill.category)),
                    title: const Text('Category'),
                    subtitle: Text(bill.category.label),
                  ),
                  if (bill.lastPaidAt != null)
                    ListTile(
                      leading: const Icon(Icons.check_circle_outline),
                      title: const Text('Last paid'),
                      subtitle: Text(
                          localizations.formatMediumDate(bill.lastPaidAt!)),
                    ),
                  if (bill.notes.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.notes),
                      title: const Text('Notes'),
                      subtitle: Text(bill.notes),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text('Split equally',
                        style: theme.textTheme.titleSmall),
                  ),
                  for (final entry in shares.entries)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        child: Text(session.memberName(entry.key)[0]),
                      ),
                      title: Text(session.memberName(entry.key)),
                      trailing: Text(formatCents(entry.value),
                          style: theme.textTheme.titleSmall),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            if (!bill.isPaid) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Mark as Paid'),
                onPressed: () => _markPaid(context),
              ),
              const SizedBox(height: 8),
              Text(
                bill.isRepeating
                    ? 'This adds the payment to expenses and moves the bill '
                        'to its next due date.'
                    : 'This adds the payment to expenses.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
