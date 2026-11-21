import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/expenses/models/bill.dart';
import 'package:homesync/features/expenses/models/expense.dart';

import 'helpers.dart';

void main() {
  testWidgets('add an expense split equally; Alex then owes me',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Finances');
    expect(find.text('You are all settled up'), findsOneWidget);

    await tester.tap(find.text('Add Expense'));
    await tester.pumpAndSettle();

    // Saving an empty form shows the missing fields.
    await tester.tap(find.widgetWithText(FilledButton, 'Add Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a title'), findsOneWidget);
    expect(find.text('Please enter an amount'), findsOneWidget);

    await enterField(tester, 'Title', 'Groceries');
    await enterField(tester, 'Amount', '30');
    await tester.pump();
    // Everyone is selected at first; leave Priya (invited) out.
    expect(find.text(r'$10.00 each'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Priya (invited)'));
    await tester.pumpAndSettle();
    expect(find.text(r'$15.00 each'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add Expense'));
    await tester.pumpAndSettle();

    final expense = setup.backend.expenses[setup.householdId]!.values.single;
    expect(expense.amountCents, 3000);
    expect(expense.paidById, 'ada@example.com');
    expect(expense.shares,
        {'ada@example.com': 1500, 'alex@example.com': 1500});

    expect(find.text('You are owed'), findsOneWidget);
    expect(find.text(r'Alex owes you $15.00'), findsOneWidget);
  });

  testWidgets('custom split must add up before it can be saved',
      (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Finances');
    await tester.tap(find.text('Add Expense'));
    await tester.pumpAndSettle();

    await enterField(tester, 'Title', 'Pizza');
    await enterField(tester, 'Amount', '20');
    await tester.tap(find.widgetWithText(FilterChip, 'Priya (invited)'));
    await tester.tap(find.text('Custom amounts'));
    await tester.pumpAndSettle();
    await enterField(tester, 'Share of Ada (you)', '5');
    await enterField(tester, 'Share of Alex', '10');
    await tester.pump();
    expect(find.text(r'$5.00 left to assign'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add Expense'));
    await tester.pumpAndSettle();
    expect(find.text('The amounts must add up to the total'), findsOneWidget);
    expect(setup.backend.expenses[setup.householdId], isEmpty);

    await enterField(tester, 'Share of Alex', '15');
    await tester.pump();
    expect(find.text('Everything is assigned'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add Expense'));
    await tester.pumpAndSettle();

    final expense = setup.backend.expenses[setup.householdId]!.values.single;
    expect(expense.splitType, SplitType.custom);
    expect(expense.shareOf('alex@example.com'), 1500);
  });

  testWidgets('settle up with someone I owe', (tester) async {
    final setup = householdWithAda();
    setup.backend.expenses[setup.householdId]!['e1'] = Expense(
      id: 'e1',
      title: 'Electricity',
      amountCents: 8000,
      paidById: 'alex@example.com',
      shares: const {'ada@example.com': 4000, 'alex@example.com': 4000},
      splitType: SplitType.equal,
      category: ExpenseCategory.utilities,
      date: DateTime.now(),
    );
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Finances');
    expect(find.text(r'You owe Alex $40.00'), findsOneWidget);

    await tester.tap(find.text('Settle up'));
    await tester.pumpAndSettle();
    expect(find.text('Pay Alex back'), findsOneWidget);
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();

    final payment = setup.backend.payments[setup.householdId]!.values.single;
    expect(payment.fromId, 'ada@example.com');
    expect(payment.toId, 'alex@example.com');
    expect(payment.amountCents, 4000);
    expect(find.text('You are all settled up'), findsOneWidget);
    expect(find.text('Ada (you) paid Alex'), findsOneWidget);
  });

  testWidgets('add a monthly bill, then mark it paid', (tester) async {
    final setup = householdWithAda();
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Finances');
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No bills yet'), findsOneWidget);

    await tester.tap(find.text('Add Bill'));
    await tester.pumpAndSettle();
    await enterField(tester, 'Bill Name', 'Wi-Fi');
    await enterField(tester, 'Amount', '60');
    await tester.tap(find.widgetWithText(TextFormField, 'Due Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Priya (invited)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add Bill'));
    await tester.pumpAndSettle();

    final bill = setup.backend.bills[setup.householdId]!.values.single;
    expect(bill.repeat, BillRepeat.monthly);
    expect(bill.splitBetweenIds, ['ada@example.com', 'alex@example.com']);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Due Today'), findsOneWidget);

    await tester.tap(find.text('Wi-Fi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as Paid'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Ada (you)'));
    await tester.pumpAndSettle();

    final paid = setup.backend.bills[setup.householdId]!.values.single;
    expect(paid.dueDate, bill.nextDueDate());
    expect(paid.lastPaidAt, isNotNull);
    final expense = setup.backend.expenses[setup.householdId]!.values.single;
    expect(expense.title, 'Wi-Fi');
    expect(expense.billId, bill.id);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Balances'));
    await tester.pumpAndSettle();
    expect(find.text(r'Alex owes you $30.00'), findsOneWidget);
  });

  testWidgets('delete an expense from its detail screen', (tester) async {
    final setup = householdWithAda();
    setup.backend.expenses[setup.householdId]!['e1'] = Expense(
      id: 'e1',
      title: 'Paper towels',
      amountCents: 900,
      paidById: 'ada@example.com',
      shares: const {'ada@example.com': 450, 'alex@example.com': 450},
      splitType: SplitType.equal,
      category: ExpenseCategory.household,
      date: DateTime.now(),
    );
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Finances');
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    expect(find.text(r'You lent $4.50'), findsOneWidget);

    await tester.tap(find.text('Paper towels'));
    await tester.pumpAndSettle();
    expect(find.text('Add receipt photos'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(setup.backend.expenses[setup.householdId], isEmpty);
    expect(find.textContaining('No expenses yet'), findsOneWidget);
  });
  testWidgets('an expense keeps several receipt photos; remove one',
      (tester) async {
    final setup = householdWithAda();
    // A tiny valid PNG, so the photos can be drawn in the test.
    final photo = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
    setup.backend.receipts[setup.householdId]!
      ..['r1'] = photo
      ..['r2'] = photo;
    setup.backend.expenses[setup.householdId]!['e1'] = Expense(
      id: 'e1',
      title: 'Weekly shop',
      amountCents: 2000,
      paidById: 'ada@example.com',
      shares: const {'ada@example.com': 1000, 'alex@example.com': 1000},
      splitType: SplitType.equal,
      category: ExpenseCategory.groceries,
      date: DateTime.now(),
      receiptIds: const ['r1', 'r2'],
    );
    await pumpApp(tester, setup.backend);
    await openTab(tester, 'Finances');
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly shop'));
    await tester.pumpAndSettle();

    expect(find.text('Receipts (2)'), findsOneWidget);
    expect(find.byTooltip('Remove photo'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Remove photo').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Receipt'), findsOneWidget);
    expect(setup.backend.expenses[setup.householdId]!['e1']!.receiptIds,
        ['r2']);
    expect(setup.backend.receipts[setup.householdId]!.keys, ['r2']);
  });
}
