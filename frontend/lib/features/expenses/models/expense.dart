enum ExpenseCategory {
  groceries('Groceries'),
  rent('Rent'),
  utilities('Utilities'),
  household('Household'),
  food('Eating out'),
  other('Other');

  const ExpenseCategory(this.label);

  final String label;
}

enum SplitType {
  equal('Equally'),
  custom('Custom amounts');

  const SplitType(this.label);

  final String label;
}

/// Something one person paid for that is shared with others.
/// All amounts are in cents (see shared/utils/money.dart).
class Expense {
  const Expense({
    this.id = '',
    required this.title,
    required this.amountCents,
    required this.paidById,
    required this.shares,
    required this.splitType,
    required this.category,
    required this.date,
    this.notes = '',
    this.receiptIds = const [],
    this.billId,
  });

  /// Empty until the expense has been saved.
  final String id;
  final String title;
  final int amountCents;

  /// The member id (email) of the person who paid.
  final String paidById;

  /// How much each person's part of the expense is, by member id. The parts
  /// always add up to [amountCents]. The payer may have a part too.
  final Map<String, int> shares;
  final SplitType splitType;
  final ExpenseCategory category;
  final DateTime date;
  final String notes;

  /// The saved receipt photos, in the order they were added. Each photo is
  /// its own document (households/{id}/receipts/{receiptId}).
  final List<String> receiptIds;

  bool get hasReceipt => receiptIds.isNotEmpty;

  /// Set when this expense was created by paying a bill.
  final String? billId;

  List<String> get splitBetweenIds => shares.keys.toList();

  /// The part of the expense that [memberId] is responsible for.
  int shareOf(String memberId) => shares[memberId] ?? 0;

  Expense copyWith({String? id, List<String>? receiptIds}) {
    return Expense(
      id: id ?? this.id,
      title: title,
      amountCents: amountCents,
      paidById: paidById,
      shares: shares,
      splitType: splitType,
      category: category,
      date: date,
      notes: notes,
      receiptIds: receiptIds ?? this.receiptIds,
      billId: billId,
    );
  }
}
