
import 'package:flutter/material.dart';
import '../../../core/session.dart';
import '../../../core/app_scope.dart';
import '../../bulletin_board/presentation/screens/bulletin_board_screen.dart';
import '../../shopping/presentation/screens/shopping_screen.dart';
import '../../chores/screens/chores_screen.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../profile/screens/settings_screen.dart';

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

  final List<IconData> _screenIcons = const [
    Icons.chat_bubble_outline,
    Icons.shopping_bag_outlined,
    Icons.checklist_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.tune,
  ];

  Future<void> _logOut() => AppScope.services(context).auth.logOut();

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
        const ShoppingScreen(),
        const ChoresScreen(),
        const FinancesScreen(),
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
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logOut,
          ),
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
              child: Icon(_screenIcons[index]),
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
