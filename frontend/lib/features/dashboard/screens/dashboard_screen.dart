

import 'package:flutter/material.dart';

import '../../../shared/services/auth_service.dart';
import '../../auth/screens/login_screen.dart';
import '../../bulletin_board/screens/bulletin_board_screen.dart';
import '../../shopping/screens/shopping_screen.dart';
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

  final List<Widget> _screens = const [
    BulletinBoardScreen(),
    ShoppingScreen(),
    ChoresScreen(),
    FinancesScreen(),
    SettingsScreen(),
  ];

  Future<void> _logOut() async {
    await AuthService.instance.logOut();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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

      body: SafeArea(
        child: _screens[_selectedIndex],
      ),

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
            icon: Icon(_screenIcons[index]),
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

// Previous Dashboard Screen

// import 'package:flutter/material.dart';

// import '../../../shared/services/auth_service.dart';
// import '../../auth/screens/login_screen.dart';

// class DashboardScreen extends StatelessWidget {
//   const DashboardScreen({super.key});

//   Future<void> _logOut(BuildContext context) async {
//     await AuthService.instance.logOut();
//     if (!context.mounted) return;
//     Navigator.of(context).pushReplacement(
//       MaterialPageRoute(builder: (_) => const LoginScreen()),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final user = AuthService.instance.currentUser;
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('HomeSync'),
//         actions: [
//           IconButton(
//             tooltip: 'Log out',
//             icon: const Icon(Icons.logout),
//             onPressed: () => _logOut(context),
//           ),
//         ],
//       ),
//       body: ListView(
//         padding: const EdgeInsets.all(24),
//         children: [
//           Text(user == null ? 'Welcome!' : 'Welcome, ${user.firstName}!',
//               style: Theme.of(context).textTheme.headlineMedium),
//           const SizedBox(height: 12),
//           const Text('A little more harmony at home. '
//               'These sections are placeholders while we build the app.'),
//           const SizedBox(height: 24),
//           for (final section in const [
//             'Household setup',
//             'Weekly calendar',
//             'Chores',
//             'Bills and expenses',
//             'Shopping list',
//             'Receipts',
//           ])
//             Card(
//                 child: ListTile(
//                     title: Text(section),
//                     subtitle: const Text('Coming in a future step'))),
//         ],
//       ),
//     );
//   }
// }
