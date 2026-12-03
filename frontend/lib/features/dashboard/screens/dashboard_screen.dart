
import 'package:flutter/material.dart';
import '../../../core/session.dart';
import '../../../core/app_scope.dart';
import '../../bulletin_board/presentation/screens/bulletin_board_screen.dart';
import '../../shopping/presentation/screens/shopping_screen.dart';
import '../../calendar/logic/task_calendar.dart';
import '../../calendar/widgets/task_calendar_dialog.dart';
import '../../chores/models/chore.dart';
import '../../chores/screens/chores_screen.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../profile/screens/settings_screen.dart';
import '../../subscription/premium.dart';
import '../../subscription/widgets/premium_lock.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final List<String> _screenTitles = const [
    'Bulletin Board',
    'Shopping List',
    'Chores',
    'Finances',
    'Settings',
  ];

  /// Shopping List and Finances need Premium.
  static const _lockedTabs = {1, 3};

  final List<IconData> _screenIcons = const [
    Icons.chat_bubble_outline,
    Icons.shopping_bag_outlined,
    Icons.checklist_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.tune,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = AppScope.session(context);

    Widget body;

    if (session.status != SessionStatus.ready ||
        session.profile == null ||
        session.household == null ||
        session.userId == null) {
      body = const Center(
        child: CircularProgressIndicator(),
      );
    } else {
      final profile = session.profile!;

      final List<Widget> screens = [
        BulletinBoardScreen(
          householdId: profile.householdId!,
          userId: session.userId!,
          userName: profile.firstName,
          repository: AppScope.services(context).bulletinBoard,
        ),
        const PremiumLock(
            feature: PremiumFeature.shopping, child: ShoppingScreen()),
        const ChoresScreen(),
        const PremiumLock(
            feature: PremiumFeature.finances, child: FinancesScreen()),
        const SettingsScreen(),
      ];

      body = SafeArea(
        child: screens[_selectedIndex],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_screenTitles[_selectedIndex]),
        actions: [
          // Log out is in Settings > Account.
          if (session.status == SessionStatus.ready) const _CalendarButton(),
        ],
      ),
      body: body,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: theme.colorScheme.surface,
        selectedItemColor: theme.colorScheme.primary,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        showUnselectedLabels: true,
        items: List.generate(
          _screenTitles.length,
          (index) => BottomNavigationBarItem(
            // A dot on Settings when someone invited you to their household.
            icon: Badge(
              isLabelVisible: _screenTitles[index] == 'Settings' &&
                  AppScope.session(context)
                      .invites
                      .any((invite) => !invite.alreadyJoined),
              child: _lockedTabs.contains(index) && !hasPremium(context)
                  // A small lock on Premium tabs for Free members.
                  ? Badge(
                      backgroundColor: Colors.transparent,
                      offset: const Offset(6, -4),
                      label: Icon(Icons.lock, size: 11,
                          color: theme.colorScheme.onSurfaceVariant),
                      child: Icon(_screenIcons[index]),
                    )
                  : Icon(_screenIcons[index]),
            ),
            label: _screenTitles[index],
          ),
        ),
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}

/// Opens the calendar of my tasks. The number shows how many are due today.
class _CalendarButton extends StatelessWidget {
  const _CalendarButton();

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final today = calendarDay(DateTime.now());
    final dueToday = (tasksByDay(session.chores, session.currentMemberId,
                from: today, to: today)[today] ??
            const [])
        .where((entry) => entry.chore.status != ChoreStatus.completed)
        .length;
    return IconButton(
      tooltip: 'My calendar',
      icon: Badge(
        isLabelVisible: dueToday > 0,
        label: Text('$dueToday'),
        child: Icon(hasPremium(context)
            ? Icons.calendar_month_outlined
            : Icons.lock_clock_outlined),
      ),
      onPressed: () => showTaskCalendar(context),
    );
  }
}
