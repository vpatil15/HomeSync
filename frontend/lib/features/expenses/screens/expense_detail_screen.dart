import 'dart:async';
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
      message: '"${expense.title}" and its receipt photos will be removed for '
          'everyone, and the balances will change.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    final navigator = Navigator.of(context);
    try {
      await repository.deleteExpense(householdId, expense);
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
                    child: Text(
                        'Split ${expense.splitType.label.toLowerCase()}',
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
                          : Text(
                              'Owes ${session.memberName(expense.paidById)}'),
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

/// The expense's receipt photos, with buttons to add more or remove one.
class _ReceiptCard extends StatefulWidget {
  const _ReceiptCard({required this.expense});

  final Expense expense;

  @override
  State<_ReceiptCard> createState() => _ReceiptCardState();
}

class _ReceiptCardState extends State<_ReceiptCard> {
  // Each photo is loaded once and kept, instead of downloading it again
  // every time the screen rebuilds.
  final Map<String, Uint8List?> _photos = {};
  final Map<String, StreamSubscription<Uint8List?>> _subscriptions = {};
  bool _adding = false;

  List<String> get _ids => widget.expense.receiptIds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSubscriptions();
  }

  @override
  void didUpdateWidget(_ReceiptCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSubscriptions();
  }

  /// Starts loading photos that were just added and stops listening to
  /// removed ones.
  void _syncSubscriptions() {
    final householdId = AppScope.readSession(context).household!.id;
    final finances = AppScope.services(context).finances;
    for (final id in _subscriptions.keys.toList()) {
      if (!_ids.contains(id)) {
        _subscriptions.remove(id)!.cancel();
        _photos.remove(id);
      }
    }
    for (final id in _ids) {
      _subscriptions[id] ??=
          finances.watchReceipt(householdId, id).listen((photo) {
        if (mounted) setState(() => _photos[id] = photo);
      }, onError: (Object _) {});
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions.values) {
      subscription.cancel();
    }
    super.dispose();
  }

  Future<void> _add() async {
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).finances;
    final photos = await pickReceiptPhotos(context, alreadyAdded: _ids.length);
    if (photos.isEmpty || !mounted) return;
    setState(() => _adding = true);
    try {
      await repository.addReceipts(householdId, widget.expense, photos);
      if (mounted) {
        showSnack(
            context,
            photos.length == 1
                ? 'Receipt saved'
                : '${photos.length} receipts saved');
      }
    } on Exception {
      if (mounted) showSnack(context, 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _remove(String receiptId) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove this photo?',
      message: 'The photo will be deleted for everyone.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    try {
      await AppScope.services(context)
          .finances
          .deleteReceipt(householdId, widget.expense.id, receiptId);
    } on Exception {
      if (mounted) {
        showSnack(context, 'Could not remove the photo. Please try again.');
      }
    }
  }

  void _open(String receiptId) {
    final loaded = [
      for (final id in _ids)
        if (_photos[id] != null) (id, _photos[id]!),
    ];
    final index = loaded.indexWhere((entry) => entry.$1 == receiptId);
    if (index < 0) return;
    showReceiptsFullScreen(context, [for (final entry in loaded) entry.$2],
        initialIndex: index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ids = _ids;
    final canAdd = ids.length < maxReceiptPhotos && !_adding;

    if (ids.isEmpty) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(_adding ? 'Saving...' : 'Add receipt photos'),
        onPressed: canAdd ? _add : null,
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                      ids.length == 1 ? 'Receipt' : 'Receipts (${ids.length})',
                      style: theme.textTheme.titleSmall),
                ),
                if (ids.length < maxReceiptPhotos)
                  TextButton.icon(
                    onPressed: canAdd ? _add : null,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(_adding ? 'Saving...' : 'Add'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ids.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final id = ids[index];
                  return ReceiptThumbnail(
                    key: ValueKey(id),
                    photo: _photos[id],
                    onTap: () => _open(id),
                    onRemove: () => _remove(id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
