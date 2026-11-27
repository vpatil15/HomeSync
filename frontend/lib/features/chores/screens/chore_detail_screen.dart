import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../logic/chore_rules.dart';
import '../models/chore.dart';
import '../widgets/chore_labels.dart';

class ChoreDetailScreen extends StatelessWidget {
  const ChoreDetailScreen({super.key, required this.choreId});

  final String choreId;

  @override
  Widget build(BuildContext context) {
    // Rebuilds whenever this chore changes, on this phone or another.
    final chore = AppScope.session(context).choreById(choreId);
    if (chore == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This task no longer exists.')),
      );
    }
    return _ChoreDetail(chore: chore);
  }
}

class _ChoreDetail extends StatelessWidget {
  const _ChoreDetail({required this.chore});

  final Chore chore;

  /// Applies a chore rule, saves the result, and shows a message (or the
  /// rule that was broken).
  Future<void> _save(
    BuildContext context,
    String successMessage,
    Chore Function() applyRule,
  ) async {
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).chores;
    try {
      await repository.updateChore(householdId, applyRule());
      if (context.mounted) _showMessage(context, successMessage);
    } on ChoreException catch (e) {
      _showMessage(context, e.message);
    } on Exception {
      if (context.mounted) {
        _showMessage(context, 'Could not save. Please try again.');
      }
    }
  }

  Future<void> _approve(BuildContext context, String me) async {
    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).chores;
    try {
      final approved = ChoreRules.approve(chore, byMemberId: me);
      await repository.approveChore(
        householdId,
        approved,
        nextOccurrence: ChoreRules.nextOccurrence(approved),
      );
      if (!context.mounted) return;
      _showMessage(
          context,
          chore.isRepeating
              ? 'Approved. The next one is on the list.'
              : 'Task approved and completed');
    } on ChoreException catch (e) {
      _showMessage(context, e.message);
    } on Exception {
      if (context.mounted) {
        _showMessage(context, 'Could not save. Please try again.');
      }
    }
  }

  /// Anyone in the household can clear a completed task from the list.
  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this task?',
      message: '"${chore.title}" will be removed for everyone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final householdId = AppScope.readSession(context).household!.id;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.services(context)
          .chores
          .deleteChore(householdId, chore.id);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Task deleted')));
    } on Exception {
      if (context.mounted) {
        _showMessage(context, 'Could not delete. Please try again.');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Shows a list of people and returns the id of the one tapped.
  Future<String?> _pickMember(
    BuildContext context, {
    required String title,
    required List<String> memberIds,
    String? currentId,
  }) {
    final session = AppScope.readSession(context);
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final id in memberIds)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(id),
              child: Row(
                children: [
                  Expanded(child: Text(session.memberName(id))),
                  if (id == currentId) const Icon(Icons.check, size: 20),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _changeApprover(BuildContext context) async {
    final newApproverId = await _pickMember(
      context,
      title: 'Choose approver',
      // Anyone in the household can approve, not only the collaborators.
      memberIds: [
        for (final member in AppScope.readSession(context).members) member.id,
      ],
      currentId: chore.approverId,
    );
    if (newApproverId == null || !context.mounted) return;
    final name = AppScope.readSession(context).memberName(newApproverId);
    await _save(
      context,
      '$name is now the approver',
      () => ChoreRules.changeApprover(chore, newApproverId),
    );
  }

  Future<void> _handOver(BuildContext context) async {
    final session = AppScope.readSession(context);
    final me = session.currentMemberId;
    final available = session.members
        .map((member) => member.id)
        .where((id) => !chore.collaboratorIds.contains(id))
        .toList();
    if (available.isEmpty) {
      _showMessage(
          context,
          'Everyone in the household is already on this task. Invite more '
          'people from Settings.');
      return;
    }
    final toId = await _pickMember(
      context,
      title: 'Hand over to',
      memberIds: available,
    );
    if (toId == null || !context.mounted) return;
    await _save(
      context,
      'Task handed over to ${session.memberName(toId)}',
      () => ChoreRules.handOver(chore, fromMemberId: me, toMemberId: toId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final session = AppScope.session(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Task Details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(chore.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            _StatusBanner(chore: chore),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Due'),
                    subtitle: Text('${dueDateLabel(context, chore.dueDate)} · '
                        '${localizations.formatFullDate(chore.dueDate)}'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.repeat),
                    title: const Text('Repeats'),
                    subtitle: Text(chore.repeat.label),
                  ),
                  ListTile(
                    leading: Icon(Icons.speed,
                        color: difficultyColor(chore.difficulty)),
                    title: const Text('Difficulty'),
                    subtitle: Text(chore.difficulty.label),
                  ),
                  if (chore.notes.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.notes),
                      title: const Text('Notes'),
                      subtitle: Text(chore.notes),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
                    title: const Text('Approver'),
                    subtitle: Text(session.memberName(chore.approverId)),
                    trailing: chore.status == ChoreStatus.completed
                        ? null
                        : TextButton(
                            onPressed: () => _changeApprover(context),
                            child: const Text('Change'),
                          ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text('Collaborators',
                        style: theme.textTheme.titleSmall),
                  ),
                  for (final id in chore.collaboratorIds)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        child: Text(session.memberName(id)[0]),
                      ),
                      title: Text(session.memberName(id)),
                      trailing: id == chore.approverId
                          ? const Chip(
                              label: Text('Approver'),
                              visualDensity: VisualDensity.compact,
                            )
                          : null,
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ..._actions(context, session),
          ],
        ),
      ),
    );
  }

  /// The buttons at the bottom change with the task's status and with
  /// whether you are a collaborator or the approver.
  List<Widget> _actions(BuildContext context, Session session) {
    final me = session.currentMemberId;
    final isCollaborator = chore.collaboratorIds.contains(me);
    final isApprover = chore.approverId == me;
    const buttonSize = Size.fromHeight(48);

    switch (chore.status) {
      case ChoreStatus.open:
        if (!isCollaborator) {
          final doers =
              chore.collaboratorIds.map(session.memberName).join(', ');
          return [
            _InfoText(isApprover
                ? "You're the approver. Once $doers marks this task as "
                    "completed, you'll see Approve and Send Back here."
                : 'Only collaborators can mark this task as completed.'),
          ];
        }
        return [
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: buttonSize),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Mark as Completed'),
            onPressed: () => _save(
              context,
              'Sent to ${session.memberName(chore.approverId)} for approval',
              () => ChoreRules.markCompleted(chore, byMemberId: me),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: buttonSize),
            icon: const Icon(Icons.swap_horiz),
            label: const Text("Hand Over (I can't do it)"),
            onPressed: () => _handOver(context),
          ),
        ];
      case ChoreStatus.awaitingApproval:
        if (!isApprover) {
          return [
            _InfoText('Waiting for ${session.memberName(chore.approverId)} '
                'to approve this task.'),
          ];
        }
        return [
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: buttonSize),
            icon: const Icon(Icons.thumb_up_alt_outlined),
            label: const Text('Approve'),
            onPressed: () => _approve(context, me),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: buttonSize),
            icon: const Icon(Icons.undo),
            label: const Text('Send Back (not done yet)'),
            onPressed: () => _save(
              context,
              'Task sent back',
              () => ChoreRules.sendBack(chore, byMemberId: me),
            ),
          ),
        ];
      case ChoreStatus.completed:
        return [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: buttonSize,
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete Task'),
            onPressed: () => _delete(context),
          ),
        ];
    }
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.chore});

  final Chore chore;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final color = statusColor(context, chore);
    final String message;
    switch (chore.status) {
      case ChoreStatus.open:
        message = chore.isOverdue
            ? 'This task is overdue.'
            : 'This task is not done yet.';
      case ChoreStatus.awaitingApproval:
        message = '${session.memberName(chore.markedDoneById!)} marked this '
            'done. Waiting for ${session.memberName(chore.approverId)} to approve.';
      case ChoreStatus.completed:
        message = 'Approved by ${session.memberName(chore.approverId)}.';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(statusLabel(chore),
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(message),
        ],
      ),
    );
  }
}

class _InfoText extends StatelessWidget {
  const _InfoText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
    );
  }
}
