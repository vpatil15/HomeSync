
import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../../auth/data/auth_repository.dart';
import '../../household/screens/household_details_screen.dart';
import '../../household/screens/members_screen.dart';
import '../../household/widgets/invite_member_dialog.dart';
import '../models/user_profile.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Settings',
        style: TextStyle(fontSize: 24),
      ),
    );
  }
}
