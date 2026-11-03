import 'expense.dart';

enum BillRepeat {
  never('Does not repeat'),
  weekly('Every week'),
  monthly('Every month');

  const BillRepeat(this.label);

  final String label;
}

/// A cost that comes up on a due date, like rent or Wi-Fi. Paying a bill
/// adds an expense split equally between [splitBetweenIds]. A repeating bill
/// then moves to its next due date; a one-time bill is marked paid.
class Bill {
  const Bill({
    this.id = '',
    required this.name,
    required this.amountCents,
    required this.dueDate,
    required this.repeat,
    required this.category,
    required this.splitBetweenIds,
    this.notes = '',
    this.isPaid = false,
    this.lastPaidAt,
  });

  /// Empty until the bill has been saved.
  final String id;
  final String name;
  final int amountCents;

  /// Only the date part is used.
  final DateTime dueDate;
  final BillRepeat repeat;
  final ExpenseCategory category;

  /// Member ids (emails) who share this bill. Never empty.
  final List<String> splitBetweenIds;
  final String notes;

  /// Only one-time bills become paid; repeating ones move to the next date.
  final bool isPaid;
  final DateTime? lastPaidAt;

  bool get isRepeating => repeat != BillRepeat.never;

  bool get isOverdue {
    if (isPaid) return false;
    final now = DateTime.now();
    return dueDate.isBefore(DateTime(now.year, now.month, now.day));
  }

  Bill copyWith({
    String? id,
    DateTime? dueDate,
    bool? isPaid,
    DateTime? lastPaidAt,
  }) {
    return Bill(
      id: id ?? this.id,
      name: name,
      amountCents: amountCents,
      dueDate: dueDate ?? this.dueDate,
      repeat: repeat,
      category: category,
      splitBetweenIds: splitBetweenIds,
      notes: notes,
      isPaid: isPaid ?? this.isPaid,
      lastPaidAt: lastPaidAt ?? this.lastPaidAt,
    );
  }

  DateTime nextDueDate() {
    switch (repeat) {
      case BillRepeat.never:
        return dueDate;
      case BillRepeat.weekly:
        return DateTime(dueDate.year, dueDate.month, dueDate.day + 7);
      case BillRepeat.monthly:
        // Keep the same day, but stay inside shorter months (Jan 31 -> Feb 28).
        final lastDayOfNextMonth =
            DateTime(dueDate.year, dueDate.month + 2, 0).day;
        final day =
            dueDate.day > lastDayOfNextMonth ? lastDayOfNextMonth : dueDate.day;
        return DateTime(dueDate.year, dueDate.month + 1, day);
    }
  }
}
