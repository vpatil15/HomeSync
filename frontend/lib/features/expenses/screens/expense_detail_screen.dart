import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../models/expense.dart';
import '../widgets/finance_labels.dart';
import '../widgets/receipt_picker.dart';
import 'edit_expense_screen.dart';

class ExpenseDetailScreen extends StatelessWidget {
  const ExpenseDetailScreen({super.key, required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context) {
    // Rebuilds whenever this expense changes, on this phone or another.
    final expense = AppScope.session(context).expenseById(expenseId);
    if (expense == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This expense no longer exists.')),
      );
    }
    return _ExpenseDetail(expense: expense);
  }
}

class _ExpenseDetail extends StatelessWidget {
  const _ExpenseDetail({required this.expense});

  final Expense expense;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete expense?',
      message: '"${expense.title}" and its receipt photo will be removed for '
          'everyone, and the balances will change.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    final navigator = Navigator.of(context);
    try {
      await repository.deleteExpense(householdId, expense.id);
      navigator.pop();
      if (context.mounted) showSnack(context, 'Expense deleted');
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Could not delete. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);
    final me = session.currentMemberId;
    final myPart = myPartCents(expense, me);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EditExpenseScreen(expense: expense),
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
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  child: Icon(categoryIcon(expense.category)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(expense.title, style: theme.textTheme.titleLarge),
                      Text(
                          '${expense.category.label} · '
                          '${friendlyDate(context, expense.date)}',
                          style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(formatCents(expense.amountCents),
                style: theme.textTheme.displaySmall),
            const SizedBox(height: 4),
            Text(
              myPartLabel(expense, me),
              style: TextStyle(
                color: balanceColor(context, myPart),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Paid by'),
                    subtitle: Text(session.memberName(expense.paidById)),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text('Split ${expense.splitType.label.toLowerCase()}',
                        style: theme.textTheme.titleSmall),
                  ),
                  for (final entry in expense.shares.entries)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        child: Text(session.memberName(entry.key)[0]),
                      ),
                      title: Text(session.memberName(entry.key)),
                      subtitle: entry.key == expense.paidById
                          ? const Text('Paid for everyone')
                          : Text('Owes ${session.memberName(expense.paidById)}'),
                      trailing: Text(formatCents(entry.value),
                          style: theme.textTheme.titleSmall),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            if (expense.notes.isNotEmpty || expense.billId != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    if (expense.billId != null)
                      const ListTile(
                        leading: Icon(Icons.event_repeat_outlined),
                        title: Text('Added when a bill was paid'),
                      ),
                    if (expense.notes.isNotEmpty)
                      ListTile(
                        leading: const Icon(Icons.notes),
                        title: const Text('Notes'),
                        subtitle: Text(expense.notes),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            _ReceiptCard(expense: expense),
          ],
        ),
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.expense});

  final Expense expense;

  Future<void> _addOrReplace(BuildContext context) async {
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    final photo = await pickReceiptPhoto(context);
    if (photo == null || !context.mounted) return;
    try {
      await repository.saveReceipt(householdId, expense.id, photo);
      if (context.mounted) showSnack(context, 'Receipt saved');
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Could not save the photo. Please try again.');
      }
    }
  }

  Future<void> _remove(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove receipt?',
      message: 'The photo will be deleted for everyone.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    try {
      await AppScope.services(context)
          .finances
          .deleteReceipt(householdId, expense.id);
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Could not remove the photo. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!expense.hasReceipt) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Add receipt photo'),
        onPressed: () => _addOrReplace(context),
      );
    }

    final householdId = AppScope.readSession(context).household!.id;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Row(
              children: [
                Expanded(
                    child: Text('Receipt', style: theme.textTheme.titleSmall)),
                TextButton(
                  onPressed: () => _addOrReplace(context),
                  child: const Text('Replace'),
                ),
                TextButton(
                  onPressed: () => _remove(context),
                  child: const Text('Remove'),
                ),
              ],
            ),
          ),
          _ReceiptImage(householdId: householdId, expenseId: expense.id),
        ],
      ),
    );
  }
}

/// Loads the photo once and keeps listening, instead of starting a new
/// download every time the screen rebuilds.
class _ReceiptImage extends StatefulWidget {
  const _ReceiptImage({required this.householdId, required this.expenseId});

  final String householdId;
  final String expenseId;

  @override
  State<_ReceiptImage> createState() => _ReceiptImageState();
}

class _ReceiptImageState extends State<_ReceiptImage> {
  late final Stream<Uint8List?> _photo = AppScope.services(context)
      .finances
      .watchReceipt(widget.householdId, widget.expenseId);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Uint8List?>(
      stream: _photo,
      builder: (context, snapshot) {
        final photo = snapshot.data;
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Could not load the photo.'),
          );
        }
        if (photo == null) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return InkWell(
          onTap: () => showReceiptFullScreen(context, photo),
          child: Image.memory(photo, height: 240, fit: BoxFit.cover),
        );
      },
    );
  }
}
