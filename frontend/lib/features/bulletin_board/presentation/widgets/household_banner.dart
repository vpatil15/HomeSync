import 'package:flutter/material.dart';

import '../../../../core/app_scope.dart';
import '../../../../core/session.dart';
import '../../../calendar/logic/task_calendar.dart';
import '../../../calendar/widgets/task_calendar_dialog.dart';
import '../../../chores/models/chore.dart';
import '../../../profile/widgets/member_avatar.dart';

/// A small summary at the top of the Bulletin Board: who lives here, and
/// what needs attention today.
class HouseholdBanner extends StatelessWidget {
  const HouseholdBanner({super.key});

  /// Most avatars shown; the rest appear as "+n".
  static const _maxAvatars = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);
    final household = session.household;
    if (household == null) return const SizedBox.shrink();

    final living = session.members.where((m) => !m.isInvited).toList();
    final tasks = _myTasksDueToday(session);
    final bills = _myBillsDueThisWeek(session);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AvatarStack(
                  householdId: household.id,
                  members: [
                    for (final m in living.take(_maxAvatars))
                      (uid: m.uid, initials: _initials(m.name)),
                  ],
                  extra: living.length - _maxAvatars,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        household.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        living.length == 1
                            ? 'Just you so far'
                            : '${living.length} people live here',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _InfoChip(
                  icon: Icons.task_alt,
                  label: tasks == 0
                      ? 'No tasks due today'
                      : '$tasks ${tasks == 1 ? 'task' : 'tasks'} due',
                  highlight: tasks > 0,
                  onTap: () => showTaskCalendar(context),
                ),
                _InfoChip(
                  icon: Icons.receipt_long_outlined,
                  label: bills == 0
                      ? 'No bills this week'
                      : '$bills ${bills == 1 ? 'bill' : 'bills'} this week',
                  highlight: bills > 0,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// My unfinished tasks for today (the same ones the calendar button
  /// counts, including repeating tasks), plus any that are overdue.
  static int _myTasksDueToday(Session session) {
    final me = session.currentMemberId;
    final today = calendarDay(DateTime.now());
    final ids = <String>{
      for (final entry in tasksByDay(session.chores, me,
              from: today, to: today)[today] ??
          const <CalendarEntry>[])
        if (entry.chore.status != ChoreStatus.completed) entry.chore.id,
      for (final chore in session.chores)
        if (chore.collaboratorIds.contains(me) && chore.isOverdue) chore.id,
    };
    return ids.length;
  }

  /// Unpaid bills I share that are overdue or due in the next 7 days.
  static int _myBillsDueThisWeek(Session session) {
    final now = DateTime.now();
    final weekAhead = DateTime(now.year, now.month, now.day + 8);
    return session.bills
        .where((b) =>
            !b.isPaid &&
            b.splitBetweenIds.contains(session.currentMemberId) &&
            b.dueDate.isBefore(weekAhead))
        .length;
  }

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    return words
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
  }
}

/// Member pictures overlapping each other, like a group chat.
class _AvatarStack extends StatelessWidget {
  const _AvatarStack({
    required this.householdId,
    required this.members,
    required this.extra,
  });

  final String householdId;
  final List<({String? uid, String initials})> members;
  final int extra;

  static const _size = 36.0;
  static const _overlap = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = members.length + (extra > 0 ? 1 : 0);
    Widget ring(Widget child) => Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            shape: BoxShape.circle,
          ),
          child: child,
        );
    final fallbackStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onPrimaryContainer,
    );

    return SizedBox(
      width: count == 0 ? 0 : _size + (count - 1) * (_size - _overlap),
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < members.length; i++)
            Positioned(
              left: i * (_size - _overlap),
              child: ring(
                members[i].uid == null
                    ? CircleAvatar(
                        radius: _size / 2 - 2,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(members[i].initials, style: fallbackStyle),
                      )
                    : MemberAvatar(
                        householdId: householdId,
                        uid: members[i].uid!,
                        radius: _size / 2 - 2,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        fallback:
                            Text(members[i].initials, style: fallbackStyle),
                      ),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: members.length * (_size - _overlap),
              child: ring(CircleAvatar(
                radius: _size / 2 - 2,
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Text('+$extra', style: fallbackStyle),
              )),
            ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.highlight,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background =
        highlight ? scheme.tertiaryContainer : scheme.surfaceContainerHighest;
    final foreground =
        highlight ? scheme.onTertiaryContainer : scheme.onSurfaceVariant;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
