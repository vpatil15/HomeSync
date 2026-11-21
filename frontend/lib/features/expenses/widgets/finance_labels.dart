import 'package:flutter/material.dart';

import '../../../core/session.dart';
import '../../../shared/utils/money.dart';
import '../models/bill.dart';
import '../models/expense.dart';

/// Small helpers that turn money data into text, icons and colors.

IconData categoryIcon(ExpenseCategory category) {
  switch (category) {
    case ExpenseCategory.groceries:
      return Icons.local_grocery_store_outlined;
    case ExpenseCategory.rent:
      return Icons.home_outlined;
    case ExpenseCategory.utilities:
      return Icons.bolt_outlined;
    case ExpenseCategory.household:
      return Icons.cleaning_services_outlined;
    case ExpenseCategory.food:
      return Icons.restaurant_outlined;
    case ExpenseCategory.other:
      return Icons.receipt_long_outlined;
  }
}

/// "Today", "Tomorrow", "Yesterday" or a date like "Oct 3, 2026".
String friendlyDate(BuildContext context, DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final days = day.difference(today).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days == -1) return 'Yesterday';
  return MaterialLocalizations.of(context).formatMediumDate(date);
}

/// Green when someone owes me, red when I owe them.
Color balanceColor(BuildContext context, int cents) {
  if (cents > 0) return Colors.green.shade700;
  if (cents < 0) return Theme.of(context).colorScheme.error;
  return Theme.of(context).colorScheme.outline;
}

/// "Alex owes you $5.00" or "You owe Alex $5.00".
String balanceSentence(Session session, String otherId, int cents) {
  final name = session.memberName(otherId);
  return cents > 0
      ? '$name owes you ${formatCents(cents)}'
      : 'You owe $name ${formatCents(-cents)}';
}

/// What an expense means for me: "You lent $20.00", "You owe $10.00"...
String myPartLabel(Expense expense, String me) {
  final myShare = expense.shareOf(me);
  if (expense.paidById == me) {
    final lent = expense.amountCents - myShare;
    return lent > 0 ? 'You lent ${formatCents(lent)}' : 'You paid';
  }
  if (myShare > 0) return 'You owe ${formatCents(myShare)}';
  return 'Not involved';
}

int myPartCents(Expense expense, String me) {
  if (expense.paidById == me) return expense.amountCents - expense.shareOf(me);
  return -expense.shareOf(me);
}

String billStatusLabel(BuildContext context, Bill bill) {
  if (bill.isPaid) return 'Paid';
  if (bill.isOverdue)
    return 'Overdue · was due ${friendlyDate(context, bill.dueDate)}';
  return 'Due ${friendlyDate(context, bill.dueDate)}';
}

Color billStatusColor(BuildContext context, Bill bill) {
  final colors = Theme.of(context).colorScheme;
  if (bill.isPaid) return Colors.green.shade700;
  if (bill.isOverdue) return colors.error;
  return colors.primary;
}
