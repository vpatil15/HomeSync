import '../models/chore.dart';

/// Thrown when a chore action breaks a rule. [message] is safe to show.
class ChoreException implements Exception {
  const ChoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The chore rules, as plain functions. Each one checks the rule and returns
/// the updated chore without saving it, so the rules are easy to test.
/// The Firestore security rules (backend/firestore.rules) enforce the same
/// rules on the server.
class ChoreRules {
  ChoreRules._();

  static Chore create({
    required String title,
    String notes = '',
    required DateTime dueDate,
    required ChoreRepeat repeat,
    required ChoreDifficulty difficulty,
    required List<String> collaboratorIds,
    required String approverId,
  }) {
    if (title.trim().isEmpty) {
      throw const ChoreException('Please enter a task name.');
    }
    if (collaboratorIds.isEmpty) {
      throw const ChoreException('Please choose at least one collaborator.');
    }
    if (!collaboratorIds.contains(approverId)) {
      throw const ChoreException(
          'The approver must be one of the collaborators.');
    }
    return Chore(
      title: title.trim(),
      notes: notes.trim(),
      dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
      repeat: repeat,
      difficulty: difficulty,
      collaboratorIds: [...collaboratorIds],
      approverId: approverId,
    );
  }

  /// A collaborator says the task is done. It still needs the approver.
  static Chore markCompleted(Chore chore, {required String byMemberId}) {
    if (chore.status != ChoreStatus.open) {
      throw const ChoreException('This task is not open.');
    }
    if (!chore.collaboratorIds.contains(byMemberId)) {
      throw const ChoreException('Only collaborators can mark this task done.');
    }
    return chore.copyWith(
      status: ChoreStatus.awaitingApproval,
      markedDoneById: byMemberId,
    );
  }

  /// The approver confirms the task is done.
  static Chore approve(Chore chore, {required String byMemberId}) {
    _checkApprover(chore, byMemberId);
    return chore.copyWith(
      status: ChoreStatus.completed,
      approvedAt: DateTime.now(),
    );
  }

  /// The next copy of an approved repeating task, or null if it does not
  /// repeat.
  static Chore? nextOccurrence(Chore chore) {
    if (!chore.isRepeating) return null;
    return Chore(
      title: chore.title,
      notes: chore.notes,
      dueDate: chore.nextDueDate(),
      repeat: chore.repeat,
      difficulty: chore.difficulty,
      collaboratorIds: [...chore.collaboratorIds],
      approverId: chore.approverId,
    );
  }

  /// The approver says the task is not done yet, so it goes back to open.
  static Chore sendBack(Chore chore, {required String byMemberId}) {
    _checkApprover(chore, byMemberId);
    return chore.copyWith(status: ChoreStatus.open, clearMarkedDoneBy: true);
  }

  /// Makes a different collaborator the approver.
  static Chore changeApprover(Chore chore, String newApproverId) {
    if (chore.status == ChoreStatus.completed) {
      throw const ChoreException('This task is already completed.');
    }
    if (!chore.collaboratorIds.contains(newApproverId)) {
      throw const ChoreException(
          'The approver must be one of the collaborators.');
    }
    return chore.copyWith(approverId: newApproverId);
  }

  /// A collaborator who cannot do the task gives their place to someone else.
  /// If they were the approver, the new person becomes the approver too.
  static Chore handOver(
    Chore chore, {
    required String fromMemberId,
    required String toMemberId,
  }) {
    if (chore.status != ChoreStatus.open) {
      throw const ChoreException('Only open tasks can be handed over.');
    }
    final index = chore.collaboratorIds.indexOf(fromMemberId);
    if (index == -1) {
      throw const ChoreException('Only collaborators can hand over this task.');
    }
    if (chore.collaboratorIds.contains(toMemberId)) {
      throw const ChoreException('That person is already on this task.');
    }
    final collaborators = [...chore.collaboratorIds]..[index] = toMemberId;
    return chore.copyWith(
      collaboratorIds: collaborators,
      approverId:
          chore.approverId == fromMemberId ? toMemberId : chore.approverId,
    );
  }

  static void _checkApprover(Chore chore, String memberId) {
    if (chore.status != ChoreStatus.awaitingApproval) {
      throw const ChoreException('This task is not waiting for approval.');
    }
    if (memberId != chore.approverId) {
      throw const ChoreException('Only the approver can do this.');
    }
  }
}
