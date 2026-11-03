import '../models/bill.dart';
import '../models/expense.dart';
import '../models/payment.dart';

/// Thrown when a finance action breaks a rule. [message] is safe to show.
class FinanceException implements Exception {
  const FinanceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The money rules, as plain functions that return new objects without
/// saving them, so they are easy to test. All amounts are in cents.
class FinanceRules {
  FinanceRules._();

  /// Splits [totalCents] between [memberIds] as evenly as possible. Leftover
  /// cents go to the first people, so the parts always add up exactly:
  /// $10.00 between 3 people is $3.34, $3.33, $3.33.
  static Map<String, int> splitEqually(int totalCents, List<String> memberIds) {
    if (memberIds.isEmpty) return const {};
    final base = totalCents ~/ memberIds.length;
    final leftover = totalCents % memberIds.length;
    return {
      for (var i = 0; i < memberIds.length; i++)
        memberIds[i]: base + (i < leftover ? 1 : 0),
    };
  }

  static Expense createExpense({
    required String title,
    required int amountCents,
    required String paidById,
    required SplitType splitType,
    required List<String> splitBetweenIds,
    Map<String, int> customShares = const {},
    required ExpenseCategory category,
    required DateTime date,
    String notes = '',
    String? billId,
  }) {
    if (title.trim().isEmpty) {
      throw const FinanceException('Please enter a title.');
    }
    if (amountCents <= 0) {
      throw const FinanceException('The amount must be more than \$0.');
    }
    if (paidById.isEmpty) {
      throw const FinanceException('Please choose who paid.');
    }
    if (splitBetweenIds.isEmpty) {
      throw const FinanceException('Please choose who to split with.');
    }

    final Map<String, int> shares;
    if (splitType == SplitType.equal) {
      shares = splitEqually(amountCents, splitBetweenIds);
    } else {
      shares = {for (final id in splitBetweenIds) id: customShares[id] ?? 0};
      if (shares.values.any((share) => share < 0)) {
        throw const FinanceException('Amounts cannot be negative.');
      }
      final total = shares.values.fold(0, (sum, share) => sum + share);
      if (total != amountCents) {
        throw const FinanceException(
            'The custom amounts must add up to the total.');
      }
    }

    return Expense(
      title: title.trim(),
      amountCents: amountCents,
      paidById: paidById,
      shares: shares,
      splitType: splitType,
      category: category,
      date: DateTime(date.year, date.month, date.day),
      notes: notes.trim(),
      billId: billId,
    );
  }

  static Bill createBill({
    required String name,
    required int amountCents,
    required DateTime dueDate,
    required BillRepeat repeat,
    required ExpenseCategory category,
    required List<String> splitBetweenIds,
    String notes = '',
  }) {
    if (name.trim().isEmpty) {
      throw const FinanceException('Please enter a bill name.');
    }
    if (amountCents <= 0) {
      throw const FinanceException('The amount must be more than \$0.');
    }
    if (splitBetweenIds.isEmpty) {
      throw const FinanceException('Please choose who shares this bill.');
    }
    return Bill(
      name: name.trim(),
      amountCents: amountCents,
      dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
      repeat: repeat,
      category: category,
      splitBetweenIds: [...splitBetweenIds],
      notes: notes.trim(),
    );
  }

  /// Paying a bill: returns the expense to add and the updated bill.
  /// A repeating bill moves to its next due date; a one-time bill is paid.
  static ({Expense expense, Bill bill}) payBill(
    Bill bill, {
    required String paidById,
    DateTime? paidOn,
  }) {
    if (bill.isPaid) {
      throw const FinanceException('This bill is already paid.');
    }
    final date = paidOn ?? DateTime.now();
    final expense = createExpense(
      title: bill.name,
      amountCents: bill.amountCents,
      paidById: paidById,
      splitType: SplitType.equal,
      splitBetweenIds: bill.splitBetweenIds,
      category: bill.category,
      date: date,
      billId: bill.id,
    );
    final updated = bill.isRepeating
        ? bill.copyWith(dueDate: bill.nextDueDate(), lastPaidAt: date)
        : bill.copyWith(isPaid: true, lastPaidAt: date);
    return (expense: expense, bill: updated);
  }

  static Payment createPayment({
    required String fromId,
    required String toId,
    required int amountCents,
    required String recordedById,
    DateTime? date,
  }) {
    if (fromId == toId) {
      throw const FinanceException('Choose two different people.');
    }
    if (amountCents <= 0) {
      throw const FinanceException('The amount must be more than \$0.');
    }
    if (recordedById != fromId && recordedById != toId) {
      throw const FinanceException(
          'Only the two people involved can record a payment.');
    }
    return Payment(
      fromId: fromId,
      toId: toId,
      amountCents: amountCents,
      date: date ?? DateTime.now(),
      recordedById: recordedById,
    );
  }

  /// How much each other person owes [me], by member id. A negative number
  /// means I owe them. People who are even are left out.
  ///
  /// For every expense, each person in the split owes the payer their part.
  /// A payment from A to B reduces what A owes B.
  static Map<String, int> balancesWith(
    String me,
    List<Expense> expenses,
    List<Payment> payments,
  ) {
    final balances = <String, int>{};
    void add(String otherId, int cents) {
      balances[otherId] = (balances[otherId] ?? 0) + cents;
    }

    for (final expense in expenses) {
      if (expense.paidById == me) {
        expense.shares.forEach((id, share) {
          if (id != me) add(id, share);
        });
      } else if (expense.shares.containsKey(me)) {
        add(expense.paidById, -expense.shareOf(me));
      }
    }
    for (final payment in payments) {
      if (payment.fromId == me) add(payment.toId, payment.amountCents);
      if (payment.toId == me) add(payment.fromId, -payment.amountCents);
    }
    balances.removeWhere((_, cents) => cents == 0);
    return balances;
  }

  /// Total of all [balances]: positive means others owe me overall.
  static int totalBalance(Map<String, int> balances) =>
      balances.values.fold(0, (sum, cents) => sum + cents);
}
