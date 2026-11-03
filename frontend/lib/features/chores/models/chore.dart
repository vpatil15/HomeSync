enum ChoreDifficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const ChoreDifficulty(this.label);

  final String label;
}

enum ChoreRepeat {
  never('Does not repeat'),
  daily('Every day'),
  weekly('Every week'),
  monthly('Every month');

  const ChoreRepeat(this.label);

  final String label;
}

enum ChoreStatus {
  /// Not done yet.
  open,

  /// A collaborator marked it done; the approver has not checked it yet.
  awaitingApproval,

  /// The approver confirmed it was done.
  completed,
}

/// A household task. Chores are never changed in place: the rules in
/// chore_rules.dart return an updated copy, which is then saved.
class Chore {
  const Chore({
    this.id = '',
    required this.title,
    this.notes = '',
    required this.dueDate,
    required this.repeat,
    required this.difficulty,
    required this.collaboratorIds,
    required this.approverId,
    this.status = ChoreStatus.open,
    this.markedDoneById,
    this.approvedAt,
  });

  /// Empty until the chore has been saved.
  final String id;
  final String title;
  final String notes;

  /// Only the date part is used; the task is due by the end of that day.
  final DateTime dueDate;
  final ChoreRepeat repeat;
  final ChoreDifficulty difficulty;

  /// Household member ids (emails) working on this task. Never empty.
  final List<String> collaboratorIds;

  /// The collaborator who must approve the task before it counts as done.
  final String approverId;
  final ChoreStatus status;

  /// Who tapped "Mark as completed", and when the approver approved it.
  final String? markedDoneById;
  final DateTime? approvedAt;

  bool get isRepeating => repeat != ChoreRepeat.never;

  bool get isOverdue {
    if (status == ChoreStatus.completed) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return dueDate.isBefore(today);
  }

  Chore copyWith({
    String? id,
    DateTime? dueDate,
    List<String>? collaboratorIds,
    String? approverId,
    ChoreStatus? status,
    String? markedDoneById,
    bool clearMarkedDoneBy = false,
    DateTime? approvedAt,
    bool clearApprovedAt = false,
  }) {
    return Chore(
      id: id ?? this.id,
      title: title,
      notes: notes,
      dueDate: dueDate ?? this.dueDate,
      repeat: repeat,
      difficulty: difficulty,
      collaboratorIds: collaboratorIds ?? this.collaboratorIds,
      approverId: approverId ?? this.approverId,
      status: status ?? this.status,
      markedDoneById:
          clearMarkedDoneBy ? null : markedDoneById ?? this.markedDoneById,
      approvedAt: clearApprovedAt ? null : approvedAt ?? this.approvedAt,
    );
  }

  /// The due date for the next copy of a repeating task.
  DateTime nextDueDate() {
    switch (repeat) {
      case ChoreRepeat.never:
        return dueDate;
      case ChoreRepeat.daily:
        return DateTime(dueDate.year, dueDate.month, dueDate.day + 1);
      case ChoreRepeat.weekly:
        return DateTime(dueDate.year, dueDate.month, dueDate.day + 7);
      case ChoreRepeat.monthly:
        // Keep the same day, but stay inside shorter months (Jan 31 -> Feb 28).
        final lastDayOfNextMonth =
            DateTime(dueDate.year, dueDate.month + 2, 0).day;
        final day =
            dueDate.day > lastDayOfNextMonth ? lastDayOfNextMonth : dueDate.day;
        return DateTime(dueDate.year, dueDate.month + 1, day);
    }
  }
}
