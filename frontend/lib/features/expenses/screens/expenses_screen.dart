import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../logic/finance_rules.dart';
import '../models/bill.dart';
import '../models/expense.dart';
import '../models/payment.dart';
import '../widgets/finance_labels.dart';
import '../widgets/settle_up_dialog.dart';
import 'bill_detail_screen.dart';
import 'edit_bill_screen.dart';
import 'edit_expense_screen.dart';
import 'expense_detail_screen.dart';

/// The Finances tab: who owes whom, shared expenses, and bills.
class FinancesScreen extends StatefulWidget {
  const FinancesScreen({super.key});

  @override
  State<FinancesScreen> createState() => _FinancesScreenState();
}

class _FinancesScreenState extends State<FinancesScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final onBillsTab = _tabs.index == 2;
    return Scaffold(
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            tabs: const [
              Tab(text: 'Balances'),
              Tab(text: 'Expenses'),
              Tab(text: 'Bills'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _BalancesTab(onOpenBills: () => _tabs.animateTo(2)),
                const _ExpensesTab(),
                const _BillsTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(
            onBillsTab ? const EditBillScreen() : const EditExpenseScreen()),
        icon: const Icon(Icons.add),
        label: Text(onBillsTab ? 'Add Bill' : 'Add Expense'),
      ),
    );
  }
}

// ---------- Balances ----------

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({required this.onOpenBills});

  final VoidCallback onOpenBills;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);
    final balances = session.balances;
    final total = FinanceRules.totalBalance(balances);
    final upcomingBills =
        session.bills.where((bill) => !bill.isPaid).take(3).toList();
    final payments = session.payments;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _TotalCard(totalCents: total),
        const SizedBox(height: 24),
        Text('Balances', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (balances.isEmpty)
          const _HintCard(
            icon: Icons.handshake_outlined,
            text: 'Nobody owes anything. Add an expense to split a cost.',
          )
        else
          Card(
            child: Column(
              children: [
                for (final entry in balances.entries)
                  _BalanceTile(otherId: entry.key, cents: entry.value),
              ],
            ),
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
                child: Text('Upcoming bills',
                    style: theme.textTheme.titleMedium)),
            TextButton(onPressed: onOpenBills, child: const Text('See all')),
          ],
        ),
        if (upcomingBills.isEmpty)
          const _HintCard(
            icon: Icons.event_repeat_outlined,
            text: 'No bills yet. Add rent, Wi-Fi or utilities in the Bills tab.',
          )
        else
          for (final bill in upcomingBills) _BillTile(bill: bill),
        if (payments.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Payment history', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final payment in payments) _PaymentTile(payment: payment),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.totalCents});

  final int totalCents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = totalCents == 0
        ? theme.colorScheme.primary
        : balanceColor(context, totalCents);
    final String heading;
    if (totalCents > 0) {
      heading = 'You are owed';
    } else if (totalCents < 0) {
      heading = 'You owe';
    } else {
      heading = 'You are all settled up';
    }

    return Card(
      elevation: 0,
      color: Color.alphaBlend(color.withAlpha(30), theme.colorScheme.surface),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: theme.textTheme.titleMedium),
            if (totalCents != 0) ...[
              const SizedBox(height: 4),
              Text(
                formatCents(totalCents.abs()),
                style: theme.textTheme.displaySmall?.copyWith(color: color),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({required this.otherId, required this.cents});

  final String otherId;
  final int cents;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    return ListTile(
      leading: CircleAvatar(child: Text(session.memberName(otherId)[0])),
      title: Text(balanceSentence(session, otherId, cents)),
      subtitle: Text(
        cents > 0 ? 'They should pay you back' : 'You should pay them back',
        style: TextStyle(color: balanceColor(context, cents)),
      ),
      trailing: TextButton(
        onPressed: () => showSettleUpDialog(
          context,
          otherId: otherId,
          balanceCents: cents,
        ),
        child: const Text('Settle up'),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment});

  final Payment payment;

  Future<void> _undo(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete payment?',
      message: 'Use this if the payment was recorded by mistake. '
          'The balances will change back.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    try {
      await AppScope.services(context)
          .finances
          .deletePayment(householdId, payment.id);
      if (context.mounted) showSnack(context, 'Payment deleted');
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Could not delete. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final me = session.currentMemberId;
    final involved = payment.fromId == me || payment.toId == me;
    return ListTile(
      leading: const Icon(Icons.swap_horiz),
      title: Text('${session.memberName(payment.fromId)} paid '
          '${session.memberName(payment.toId)}'),
      subtitle: Text(friendlyDate(context, payment.date)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatCents(payment.amountCents)),
          if (involved)
            IconButton(
              tooltip: 'Delete payment',
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _undo(context),
            ),
        ],
      ),
    );
  }
}

// ---------- Expenses ----------

class _ExpensesTab extends StatefulWidget {
  const _ExpensesTab();

  @override
  State<_ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<_ExpensesTab> {
  /// Null shows every category.
  ExpenseCategory? _category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);
    final me = session.currentMemberId;
    final all = session.expenses;
    final shown = _category == null
        ? all
        : all.where((expense) => expense.category == _category).toList();

    final now = DateTime.now();
    final thisMonth = all.where(
        (e) => e.date.year == now.year && e.date.month == now.month);
    final monthTotal = thisMonth.fold(0, (sum, e) => sum + e.amountCents);
    final myMonthShare = thisMonth.fold(0, (sum, e) => sum + e.shareOf(me));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _Stat(
                      label: 'Household this month',
                      value: formatCents(monthTotal)),
                ),
                Expanded(
                  child: _Stat(
                      label: 'Your share this month',
                      value: formatCents(myMonthShare)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              for (final category in ExpenseCategory.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  avatar: Icon(categoryIcon(category), size: 18),
                  label: Text(category.label),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          _HintCard(
            icon: Icons.receipt_long_outlined,
            text: all.isEmpty
                ? 'No expenses yet. Tap "Add Expense" to split a cost.'
                : 'No ${_category!.label.toLowerCase()} expenses yet.',
          )
        else
          for (final expense in shown) _ExpenseTile(expense: expense),
        if (shown.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('${shown.length} expenses',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.titleLarge),
      ],
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final me = session.currentMemberId;
    final myPart = myPartCents(expense, me);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(child: Icon(categoryIcon(expense.category))),
        title: Row(
          children: [
            Flexible(
              child: Text(expense.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (expense.hasReceipt) ...[
              const SizedBox(width: 6),
              const Icon(Icons.photo_outlined, size: 16),
            ],
          ],
        ),
        subtitle: Text(
          '${session.memberName(expense.paidById)} paid '
          '${formatCents(expense.amountCents)} · '
          '${friendlyDate(context, expense.date)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          myPartLabel(expense, me),
          style: TextStyle(
            color: balanceColor(context, myPart),
            fontWeight: FontWeight.w600,
          ),
        ),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ExpenseDetailScreen(expenseId: expense.id),
        )),
      ),
    );
  }
}

// ---------- Bills ----------

class _BillsTab extends StatelessWidget {
  const _BillsTab();

  @override
  Widget build(BuildContext context) {
    final bills = AppScope.session(context).bills;
    if (bills.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topCenter,
          child: _HintCard(
            icon: Icons.event_repeat_outlined,
            text: 'No bills yet. Tap "Add Bill" for rent, Wi-Fi, electricity '
                'and other costs that come up again.',
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [for (final bill in bills) _BillTile(bill: bill)],
    );
  }
}

class _BillTile extends StatelessWidget {
  const _BillTile({required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final color = billStatusColor(context, bill);
    final session = AppScope.session(context);
    final myShare = bill.splitBetweenIds.contains(session.currentMemberId)
        ? FinanceRules.splitEqually(bill.amountCents, bill.splitBetweenIds)[
            session.currentMemberId]!
        : 0;

    return Opacity(
      opacity: bill.isPaid ? 0.6 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: CircleAvatar(child: Icon(categoryIcon(bill.category))),
          title: Text(bill.name),
          subtitle: Row(
            children: [
              Flexible(
                child: Text(billStatusLabel(context, bill),
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w600)),
              ),
              if (bill.isRepeating) ...[
                const SizedBox(width: 6),
                Icon(Icons.repeat, size: 16, color: color),
              ],
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatCents(bill.amountCents),
                  style: Theme.of(context).textTheme.titleSmall),
              if (myShare > 0)
                Text('You: ${formatCents(myShare)}',
                    style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => BillDetailScreen(billId: bill.id),
          )),
        ),
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: outline),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
