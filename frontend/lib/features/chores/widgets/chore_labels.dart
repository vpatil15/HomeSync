import 'package:flutter/material.dart';

import '../models/chore.dart';

/// Small helpers that turn chore data into text and colors for the screens.

String dueDateLabel(BuildContext context, DateTime dueDate) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final days = dueDate.difference(today).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days == -1) return 'Yesterday';
  return MaterialLocalizations.of(context).formatMediumDate(dueDate);
}

String statusLabel(Chore chore) {
  switch (chore.status) {
    case ChoreStatus.open:
      return chore.isOverdue ? 'Overdue' : 'To do';
    case ChoreStatus.awaitingApproval:
      return 'Waiting for approval';
    case ChoreStatus.completed:
      return 'Completed';
  }
}

Color statusColor(BuildContext context, Chore chore) {
  final colors = Theme.of(context).colorScheme;
  switch (chore.status) {
    case ChoreStatus.open:
      return chore.isOverdue ? colors.error : colors.primary;
    case ChoreStatus.awaitingApproval:
      return Colors.orange.shade800;
    case ChoreStatus.completed:
      return Colors.green.shade700;
  }
}

Color difficultyColor(ChoreDifficulty difficulty) {
  switch (difficulty) {
    case ChoreDifficulty.easy:
      return Colors.green.shade600;
    case ChoreDifficulty.medium:
      return Colors.orange.shade700;
    case ChoreDifficulty.hard:
      return Colors.red.shade600;
  }
}
