import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../household/widgets/invite_member_dialog.dart';
import '../logic/chore_rules.dart';
import '../models/chore.dart';

class CreateChoreScreen extends StatefulWidget {
  const CreateChoreScreen({super.key});

  @override
  State<CreateChoreScreen> createState() => _CreateChoreScreenState();
}

class _CreateChoreScreenState extends State<CreateChoreScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _dueDateController = TextEditingController();

  DateTime? _dueDate;
  ChoreRepeat _repeat = ChoreRepeat.never;
  ChoreDifficulty _difficulty = ChoreDifficulty.easy;
  // The person creating the task starts as a collaborator and the approver.
  late final List<String> _collaboratorIds = [
    AppScope.readSession(context).currentMemberId,
  ];
  late String? _approverId = _collaboratorIds.first;
  bool _showCollaboratorError = false;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 2),
      helpText: 'Select due date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = picked;
      _dueDateController.text =
          MaterialLocalizations.of(context).formatMediumDate(picked);
    });
  }

  void _toggleCollaborator(String memberId, bool selected) {
    setState(() {
      if (selected) {
        _collaboratorIds.add(memberId);
      } else {
        _collaboratorIds.remove(memberId);
      }
      _showCollaboratorError = false;
      // The approver must stay one of the collaborators.
      if (!_collaboratorIds.contains(_approverId)) {
        _approverId = _collaboratorIds.isEmpty ? null : _collaboratorIds.first;
      }
    });
  }

  /// Invites someone new to the household and adds them to this task.
  Future<void> _inviteCollaborator() async {
    final memberId = await showInviteMemberDialog(context);
    if (memberId == null || !mounted) return;
    _toggleCollaborator(memberId, true);
  }

  Future<void> _save() async {
    final formValid = _formKey.currentState!.validate();
    setState(() => _showCollaboratorError = _collaboratorIds.isEmpty);
    if (!formValid || _collaboratorIds.isEmpty) return;

    final householdId = AppScope.readSession(context).household!.id;
    final repository = AppScope.services(context).chores;
    setState(() => _saving = true);
    try {
      final chore = ChoreRules.create(
        title: _titleController.text,
        notes: _notesController.text,
        dueDate: _dueDate!,
        repeat: _repeat,
        difficulty: _difficulty,
        collaboratorIds: _collaboratorIds,
        approverId: _approverId!,
      );
      await repository.addChore(householdId, chore);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task created')),
      );
    } on ChoreException catch (e) {
      _showError(e.message);
    } on Exception {
      _showError('Could not save the task. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Task')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Task Name',
                  hintText: 'e.g. Take out the trash',
                  prefixIcon: Icon(Icons.edit_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a task name'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dueDateController,
                readOnly: true,
                onTap: _pickDueDate,
                decoration: const InputDecoration(
                  labelText: 'Due Date',
                  prefixIcon: Icon(Icons.event_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (_) =>
                    _dueDate == null ? 'Please select a due date' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ChoreRepeat>(
                isExpanded: true,
                initialValue: _repeat,
                decoration: const InputDecoration(
                  labelText: 'Repeat',
                  prefixIcon: Icon(Icons.repeat),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final repeat in ChoreRepeat.values)
                    DropdownMenuItem(value: repeat, child: Text(repeat.label)),
                ],
                onChanged: (value) => setState(() => _repeat = value!),
              ),
              const SizedBox(height: 24),
              Text('Difficulty', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<ChoreDifficulty>(
                segments: [
                  for (final difficulty in ChoreDifficulty.values)
                    ButtonSegment(
                        value: difficulty, label: Text(difficulty.label)),
                ],
                selected: {_difficulty},
                onSelectionChanged: (selection) =>
                    setState(() => _difficulty = selection.first),
              ),
              const SizedBox(height: 24),
              Text('Collaborators', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                  'Who is working on this task? Invited people can be added '
                  'before they join.',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final member in session.members)
                    FilterChip(
                      label: Text(member.isInvited
                          ? '${session.memberName(member.id)} (invited)'
                          : session.memberName(member.id)),
                      selected: _collaboratorIds.contains(member.id),
                      onSelected: (selected) =>
                          _toggleCollaborator(member.id, selected),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.person_add_alt_1_outlined),
                    label: const Text('Invite someone'),
                    onPressed: _inviteCollaborator,
                  ),
                ],
              ),
              if (_showCollaboratorError)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 12),
                  child: Text('Please choose at least one collaborator',
                      style: TextStyle(
                          color: theme.colorScheme.error, fontSize: 12)),
                ),
              const SizedBox(height: 24),
              // The key rebuilds the dropdown when the collaborator list
              // changes, so its options always match the chips above.
              DropdownButtonFormField<String>(
                key: ValueKey(_collaboratorIds.join(',')),
                isExpanded: true,
                initialValue: _approverId,
                decoration: const InputDecoration(
                  labelText: 'Approver',
                  helperText: 'Checks the task before it counts as done',
                  prefixIcon: Icon(Icons.verified_user_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final id in _collaboratorIds)
                    DropdownMenuItem(
                        value: id, child: Text(session.memberName(id))),
                ],
                onChanged: (value) => setState(() => _approverId = value),
                validator: (value) =>
                    value == null ? 'Please choose an approver' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Any extra details',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                child: const Text('Create Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
