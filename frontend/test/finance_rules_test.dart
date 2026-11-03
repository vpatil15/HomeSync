import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/expenses/logic/finance_rules.dart';
import 'package:homesync/features/expenses/models/bill.dart';
import 'package:homesync/features/expenses/models/expense.dart';
import 'package:homesync/shared/utils/money.dart';

void main() {
  final throwsRule = throwsA(isA<FinanceException>());

  Expense expense({
    int amount = 3000,
    String paidBy = 'me',
    List<String> split = const ['me', 'alex', 'sam'],
    SplitType type = SplitType.equal,
    Map<String, int> custom = const {},
  }) {
    return FinanceRules.createExpense(
      title: 'Groceries',
      amountCents: amount,
      paidById: paidBy,
      splitType: type,
      splitBetweenIds: split,
      customShares: custom,
      category: ExpenseCategory.groceries,
      date: DateTime(2026, 11, 1),
    );
  }

  Bill bill({BillRepeat repeat = BillRepeat.monthly, DateTime? due}) {
    return FinanceRules.createBill(
      name: 'Wi-Fi',
      amountCents: 6000,
      dueDate: due ?? DateTime(2026, 11, 5),
      repeat: repeat,
      category: ExpenseCategory.utilities,
      splitBetweenIds: const ['me', 'alex'],
    );
  }

  group('money', () {
    test('formats and reads amounts in cents', () {
      expect(formatCents(1250), r'$12.50');
      expect(formatCents(-300), r'-$3.00');
      expect(formatCents(123456789), r'$1,234,567.89');
      expect(parseCents('12.5'), 1250);
      expect(parseCents(r'$1,200'), 120000);
      expect(parseCents('0.07'), 7);
      expect(parseCents('12.345'), isNull);
      expect(parseCents('abc'), isNull);
    });
  });

  group('splitting', () {
    test('equal split gives leftover cents to the first people', () {
      expect(FinanceRules.splitEqually(1000, ['a', 'b', 'c']),
          {'a': 334, 'b': 333, 'c': 333});
      final shares = expense(amount: 1001).shares.values;
      expect(shares.reduce((a, b) => a + b), 1001);
    });

    test('custom amounts must add up to the total', () {
      final ok = expense(
        type: SplitType.custom,
        custom: {'me': 500, 'alex': 2000, 'sam': 500},
      );
      expect(ok.shareOf('alex'), 2000);
      expect(
          () => expense(
                type: SplitType.custom,
                custom: {'me': 500, 'alex': 500, 'sam': 500},
              ),
          throwsRule);
    });

    test('an expense needs a title, an amount and people', () {
      expect(() => expense(amount: 0), throwsRule);
      expect(() => expense(split: []), throwsRule);
    });
  });

  group('balances', () {
    test('everyone in the split owes the payer their part', () {
      final balances = FinanceRules.balancesWith('me', [
        expense(amount: 3000, paidBy: 'me'), // alex and sam owe me 10 each
        expense(amount: 1200, paidBy: 'alex', split: ['me', 'alex']), // I owe 6
      ], const []);
      expect(balances, {'alex': 400, 'sam': 1000});
      expect(FinanceRules.totalBalance(balances), 1400);
    });

    test('paying someone back settles the balance', () {
      final expenses = [expense(amount: 1200, paidBy: 'alex', split: ['me', 'alex'])];
      final payment = FinanceRules.createPayment(
        fromId: 'me',
        toId: 'alex',
        amountCents: 600,
        recordedById: 'me',
      );
      expect(FinanceRules.balancesWith('me', expenses, const []),
          {'alex': -600});
      expect(FinanceRules.balancesWith('me', expenses, [payment]), isEmpty);
      // Alex sees the same thing from the other side.
      expect(FinanceRules.balancesWith('alex', expenses, const []),
          {'me': 600});
    });

    test('only the two people involved can record a payment', () {
      expect(
          () => FinanceRules.createPayment(
              fromId: 'me', toId: 'alex', amountCents: 100, recordedById: 'sam'),
          throwsRule);
      expect(
          () => FinanceRules.createPayment(
              fromId: 'me', toId: 'me', amountCents: 100, recordedById: 'me'),
          throwsRule);
    });
  });

  group('bills', () {
    test('paying a repeating bill adds an expense and moves the due date', () {
      final result = FinanceRules.payBill(bill(), paidById: 'alex');
      expect(result.expense.amountCents, 6000);
      expect(result.expense.paidById, 'alex');
      expect(result.expense.shares, {'me': 3000, 'alex': 3000});
      expect(result.bill.dueDate, DateTime(2026, 12, 5));
      expect(result.bill.isPaid, isFalse);
    });

    test('a one-time bill is marked paid and cannot be paid twice', () {
      final result =
          FinanceRules.payBill(bill(repeat: BillRepeat.never), paidById: 'me');
      expect(result.bill.isPaid, isTrue);
      expect(() => FinanceRules.payBill(result.bill, paidById: 'me'),
          throwsRule);
    });

    test('monthly bills stay inside shorter months', () {
      expect(bill(due: DateTime(2027, 1, 31)).nextDueDate(),
          DateTime(2027, 2, 28));
      expect(bill(repeat: BillRepeat.weekly).nextDueDate(),
          DateTime(2026, 11, 12));
    });
  });
}
