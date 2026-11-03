import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';

/// Chips for choosing which household members share a cost. Invited people
/// can be included before they join, the same as chore collaborators.
class SplitPicker extends StatelessWidget {
  const SplitPicker({
    super.key,
    required this.selectedIds,
    required this.onChanged,
  });

  final List<String> selectedIds;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final allIds = session.members.map((member) => member.id).toList();
    final everyoneSelected = allIds.every(selectedIds.contains);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final member in session.members)
          FilterChip(
            label: Text(member.isInvited
                ? '${session.memberName(member.id)} (invited)'
                : session.memberName(member.id)),
            selected: selectedIds.contains(member.id),
            onSelected: (selected) => onChanged(selected
                // Keep the household's order, so splits are predictable.
                ? allIds
                    .where((id) => id == member.id || selectedIds.contains(id))
                    .toList()
                : selectedIds.where((id) => id != member.id).toList()),
          ),
        if (!everyoneSelected)
          ActionChip(
            avatar: const Icon(Icons.group_outlined),
            label: const Text('Everyone'),
            onPressed: () => onChanged(allIds),
          ),
      ],
    );
  }
}
