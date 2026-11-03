import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../models/chore.dart';
import '../widgets/chore_labels.dart';
import 'chore_detail_screen.dart';
import 'create_chore_screen.dart';

class ChoresScreen extends StatelessWidget {
  const ChoresScreen({super.key});

  void _openCreate(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateChoreScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds whenever anyone in the household adds or changes a chore.
    final chores = AppScope.session(context).chores;
    return Scaffold(
      body: chores.isEmpty
          ? const _EmptyChores()
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: chores.length,
              itemBuilder: (context, index) => _ChoreTile(chore: chores[index]),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreate(context),
        icon: const Icon(Icons.add),
        label: const Text('Create Task'),
      ),
    );
  }
}

class _EmptyChores extends StatelessWidget {
  const _EmptyChores();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.checklist_outlined,
                size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text('No tasks yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Tap "Create Task" to add the first chore.',
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ChoreTile extends StatelessWidget {
  const _ChoreTile({required this.chore});

  final Chore chore;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final people = chore.collaboratorIds.map(session.memberName).join(', ');
    final color = statusColor(context, chore);
    final isDone = chore.status == ChoreStatus.completed;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        leading: CircleAvatar(
          backgroundColor: difficultyColor(chore.difficulty).withAlpha(40),
          child: Icon(
            isDone ? Icons.check : Icons.cleaning_services_outlined,
            color: difficultyColor(chore.difficulty),
          ),
        ),
        title: Text(
          chore.title,
          style: TextStyle(
            decoration: isDone ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text('Due ${dueDateLabel(context, chore.dueDate)} · $people',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(statusLabel(chore),
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w600)),
                if (chore.isRepeating) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.repeat, size: 16, color: color),
                ],
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChoreDetailScreen(choreId: chore.id),
          ),
        ),
      ),
    );
  }
}
