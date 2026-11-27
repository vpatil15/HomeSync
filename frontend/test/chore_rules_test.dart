import 'package:flutter_test/flutter_test.dart';
import 'package:homesync/features/chores/logic/chore_rules.dart';
import 'package:homesync/features/chores/models/chore.dart';

void main() {
  Chore newChore({
    List<String> collaborators = const ['me', 'alex'],
    String approver = 'alex',
    ChoreRepeat repeat = ChoreRepeat.never,
    DateTime? dueDate,
  }) {
    return ChoreRules.create(
      title: 'Take out the trash',
      dueDate: dueDate ?? DateTime(2026, 10, 30),
      repeat: repeat,
      difficulty: ChoreDifficulty.easy,
      collaboratorIds: collaborators,
      approverId: approver,
    );
  }

  final throwsRule = throwsA(isA<ChoreException>());

  test('any household member can be the approver', () {
    expect(newChore(approver: 'sam').approverId, 'sam');
    expect(() => newChore(approver: ''), throwsRule);
    expect(() => newChore(collaborators: []), throwsRule);
  });

  test('task is completed only after the approver approves', () {
    final marked = ChoreRules.markCompleted(newChore(), byMemberId: 'me');
    expect(marked.status, ChoreStatus.awaitingApproval);
    expect(marked.markedDoneById, 'me');

    // Someone who is not the approver cannot approve.
    expect(() => ChoreRules.approve(marked, byMemberId: 'me'), throwsRule);

    final approved = ChoreRules.approve(marked, byMemberId: 'alex');
    expect(approved.status, ChoreStatus.completed);
    expect(approved.approvedAt, isNotNull);
  });

  test('only collaborators can mark a task done', () {
    expect(() => ChoreRules.markCompleted(newChore(), byMemberId: 'sam'),
        throwsRule);
  });

  test('approver can send a task back', () {
    final marked = ChoreRules.markCompleted(newChore(), byMemberId: 'me');
    final sentBack = ChoreRules.sendBack(marked, byMemberId: 'alex');
    expect(sentBack.status, ChoreStatus.open);
    expect(sentBack.markedDoneById, isNull);
  });

  test('approver can be changed to anyone in the household', () {
    expect(ChoreRules.changeApprover(newChore(), 'me').approverId, 'me');
    expect(ChoreRules.changeApprover(newChore(), 'sam').approverId, 'sam');
    expect(() => ChoreRules.changeApprover(newChore(), ''), throwsRule);
  });

  test('hand over replaces the collaborator and passes on the approver role',
      () {
    final handedOver = ChoreRules.handOver(newChore(approver: 'me'),
        fromMemberId: 'me', toMemberId: 'sam');
    expect(handedOver.collaboratorIds, ['sam', 'alex']);
    expect(handedOver.approverId, 'sam');

    // Cannot hand over to someone already on the task.
    expect(
        () => ChoreRules.handOver(handedOver,
            fromMemberId: 'sam', toMemberId: 'alex'),
        throwsRule);
  });

  test('repeating tasks get a next occurrence with the next due date', () {
    final weekly =
        newChore(repeat: ChoreRepeat.weekly, dueDate: DateTime(2026, 10, 30));
    final next = ChoreRules.nextOccurrence(weekly)!;
    expect(next.dueDate, DateTime(2026, 11, 6));
    expect(next.status, ChoreStatus.open);

    expect(ChoreRules.nextOccurrence(newChore()), isNull);
  });

  test('monthly repeat stays inside shorter months', () {
    final chore =
        newChore(repeat: ChoreRepeat.monthly, dueDate: DateTime(2027, 1, 31));
    expect(chore.nextDueDate(), DateTime(2027, 2, 28));
  });
}
