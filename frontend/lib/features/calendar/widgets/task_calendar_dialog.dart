import 'dart:ui';

import 'package:flutter/material.dart';

import '../../subscription/premium.dart';
import '../../subscription/widgets/premium_lock.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/app_scope.dart';
import '../../chores/models/chore.dart';
import '../../chores/screens/chore_detail_screen.dart';
import '../../chores/widgets/chore_labels.dart';
import '../../expenses/logic/finance_rules.dart';
import '../../expenses/screens/bill_detail_screen.dart';
import '../../expenses/widgets/finance_labels.dart';
import '../../../shared/utils/money.dart';
import '../logic/task_calendar.dart';

/// Opens a small calendar over the current screen with the tasks you work
/// on and the unpaid bills you share. It updates by itself when a task or
/// bill changes. Without Premium it shows blurred, with the offer.
Future<void> showTaskCalendar(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      if (hasPremium(context)) return const _TaskCalendarDialog();
      return Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(
              child: ExcludeSemantics(child: _TaskCalendarDialog())),
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: const ColoredBox(color: Colors.transparent),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Material(
                type: MaterialType.transparency,
                child: PremiumOffer(
                  feature: PremiumFeature.calendar,
                  onOpen: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _TaskCalendarDialog extends StatefulWidget {
  const _TaskCalendarDialog();

  @override
  State<_TaskCalendarDialog> createState() => _TaskCalendarDialogState();
}

class _TaskCalendarDialogState extends State<_TaskCalendarDialog> {
  final DateTime _today = calendarDay(DateTime.now());
  late DateTime _focusedDay = _today;
  late DateTime _selectedDay = _today;

  late final DateTime _firstDay = DateTime(_today.year - 1, _today.month, 1);
  late final DateTime _lastDay = DateTime(_today.year + 2, 12, 31);

  void _openTask(Chore chore) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(
      builder: (_) => ChoreDetailScreen(choreId: chore.id),
    ));
  }

  void _openBill(BillCalendarEntry entry) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(
      builder: (_) => BillDetailScreen(billId: entry.bill.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final session = AppScope.session(context);
    final entries = tasksByDay(
      session.chores,
      session.currentMemberId,
      from: _firstDay,
      to: _lastDay,
    );
    final bills = billsByDay(
      session.bills,
      session.currentMemberId,
      from: _firstDay,
      to: _lastDay,
    );
    // Tasks first, then bills.
    List<Object> entriesOn(DateTime day) => [
          ...?entries[calendarDay(day)],
          ...?bills[calendarDay(day)],
        ];
    final selected = entriesOn(_selectedDay);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('My tasks and bills',
                        style: theme.textTheme.titleMedium),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              TableCalendar<Object>(
                firstDay: _firstDay,
                lastDay: _lastDay,
                focusedDay: _focusedDay,
                // Taller rows leave room for the task boxes under each date.
                rowHeight: 56,
                daysOfWeekHeight: 20,
                availableCalendarFormats: const {CalendarFormat.month: 'Month'},
                startingDayOfWeek: StartingDayOfWeek.sunday,
                selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
                eventLoader: entriesOn,
                onDaySelected: (selectedDay, focusedDay) => setState(() {
                  _selectedDay = calendarDay(selectedDay);
                  _focusedDay = focusedDay;
                }),
                onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: theme.textTheme.titleSmall!,
                  headerPadding: const EdgeInsets.symmetric(vertical: 4),
                ),
                // Weekends look like every other day (grey looks disabled).
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: theme.textTheme.bodySmall!,
                  weekendStyle: theme.textTheme.bodySmall!,
                ),
                calendarStyle: CalendarStyle(
                  outsideDaysVisible: false,
                  defaultTextStyle: TextStyle(color: colors.onSurface),
                  weekendTextStyle: TextStyle(color: colors.onSurface),
                  todayDecoration: BoxDecoration(
                    color: colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: TextStyle(color: colors.onPrimaryContainer),
                  selectedDecoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                calendarBuilders: CalendarBuilders<Object>(
                  // Tiny boxes with each task's initials (colored by its
                  // status) and "\$" for bills. Two fit under a date; "+n"
                  // shows any more.
                  markerBuilder: (context, day, dayEntries) {
                    if (dayEntries.isEmpty) return null;
                    final extra = dayEntries.length - 2;
                    return Positioned(
                      bottom: 2,
                      left: 2,
                      right: 2,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 2,
                        runSpacing: 1,
                        children: [
                          for (final entry in dayEntries.take(2))
                            if (entry is CalendarEntry)
                              _TaskBox(
                                label: taskInitials(entry.chore.title),
                                color: entry.isUpcomingRepeat
                                    ? colors.outline
                                    : statusColor(context, entry.chore),
                              )
                            else if (entry is BillCalendarEntry)
                              _TaskBox(
                                label: r'$',
                                color: _billColor(context, entry),
                              ),
                          if (extra > 0)
                            _TaskBox(label: '+$extra', color: colors.outline),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  dueDateLabel(context, _selectedDay),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: selected.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          'Nothing due for you on this day.',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          for (final entry in selected)
                            if (entry is CalendarEntry)
                              _TaskTile(
                                entry: entry,
                                onTap: () => _openTask(entry.chore),
                              )
                            else if (entry is BillCalendarEntry)
                              _BillTile(
                                entry: entry,
                                onTap: () => _openBill(entry),
                              ),
                        ],
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                'Only your tasks and the bills you share are shown.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A task in the day's list, with all its details at a glance.
class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.entry, required this.onTap});

  final CalendarEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final chore = entry.chore;
    final details = [
      chore.difficulty.label,
      if (chore.isRepeating) chore.repeat.label,
      'Approver: ${session.memberName(chore.approverId)}',
      if (chore.collaboratorIds.length > 1)
        'With: ${chore.collaboratorIds.where((id) => id != session.currentMemberId).map(session.memberName).join(', ')}',
      if (chore.notes.isNotEmpty) chore.notes,
    ];
    final status = entry.isUpcomingRepeat ? 'Upcoming' : statusLabel(chore);
    final color = entry.isUpcomingRepeat
        ? Theme.of(context).colorScheme.outline
        : statusColor(context, chore);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(Icons.circle, size: 12, color: color),
      minLeadingWidth: 12,
      title: Text(
        chore.title,
        style: chore.status == ChoreStatus.completed
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text('$status · ${details.join(' · ')}'),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}

/// Red when overdue, amber when due, grey for a later repeat.
Color _billColor(BuildContext context, BillCalendarEntry entry) {
  if (entry.isUpcomingRepeat) return Theme.of(context).colorScheme.outline;
  if (entry.bill.isOverdue) return Theme.of(context).colorScheme.error;
  return Colors.amber.shade800;
}

/// A bill in the day's list: amount, my share and how often it repeats.
class _BillTile extends StatelessWidget {
  const _BillTile({required this.entry, required this.onTap});

  final BillCalendarEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final bill = entry.bill;
    final myShare = FinanceRules.splitEqually(
            bill.amountCents, bill.splitBetweenIds)[session.currentMemberId] ??
        0;
    final status = entry.isUpcomingRepeat
        ? 'Upcoming'
        : bill.isOverdue
            ? 'Overdue'
            : 'Bill due';
    final details = [
      formatCents(bill.amountCents),
      if (bill.splitBetweenIds.length > 1)
        'Your share ${formatCents(myShare)}',
      if (bill.isRepeating) bill.repeat.label,
    ];

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(categoryIcon(bill.category),
          size: 18, color: _billColor(context, entry)),
      minLeadingWidth: 12,
      title: Text(bill.name),
      subtitle: Text('$status · ${details.join(' · ')}'),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}

/// A very small colored box with a few letters, used inside calendar days.
class _TaskBox extends StatelessWidget {
  const _TaskBox({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 7.5,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}
