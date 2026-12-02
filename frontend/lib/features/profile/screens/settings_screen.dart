import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/session.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../../auth/data/auth_repository.dart';
import '../../household/screens/household_details_screen.dart';
import '../../household/screens/members_screen.dart';
import '../../household/widgets/household_actions.dart';
import '../../household/widgets/invite_actions.dart';
import '../../household/widgets/invite_member_dialog.dart';
import '../../household/widgets/pending_invite_card.dart';
import '../models/user_profile.dart';
import '../../subscription/premium.dart';
import '../../subscription/screens/subscription_screen.dart';
import '../widgets/member_avatar.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _invite(BuildContext context) async {
    final email = await showInviteMemberDialog(context);
    if (email != null && context.mounted) showInvitedSnack(context, email);
  }

  /// Saves a change to the person's preferences.
  Future<void> _updateProfile(BuildContext context, UserProfile updated) async {
    try {
      await AppScope.services(context).users.updateProfile(updated);
    } on Exception {
      if (context.mounted) showSnack(context, 'Could not save. Try again.');
    }
  }

  /// Turns a reminder switch on or off. Turning one on asks for permission
  /// to show notifications, and explains how to allow them if it was refused.
  Future<void> _setReminders(BuildContext context, UserProfile profile,
      NotificationSettings updated, bool turningOn) async {
    final reminders = AppScope.services(context).reminders;
    await _updateProfile(context, profile.copyWith(notifications: updated));
    if (!turningOn || await reminders.requestPermission() || !context.mounted) {
      return;
    }
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Allow notifications'),
        content: const Text('HomeSync needs permission to show reminders. '
            'You can turn on notifications for HomeSync in Settings.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (openSettings == true) await reminders.openSettings();
  }

  Future<void> _chooseTheme(BuildContext context, UserProfile profile) async {
    const labels = {
      ThemeMode.system: 'Same as phone',
      ThemeMode.light: 'Light',
      ThemeMode.dark: 'Dark',
    };
    final choice = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Theme'),
        children: [
          for (final entry in labels.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(entry.key),
              child: Row(
                children: [
                  Expanded(child: Text(entry.value)),
                  if (entry.key == profile.themeMode)
                    const Icon(Icons.check, size: 20),
                ],
              ),
            ),
        ],
      ),
    );
    if (choice != null && context.mounted) {
      await _updateProfile(context, profile.copyWith(themeMode: choice));
    }
  }

  Future<void> _changePassword(BuildContext context, String email) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Change password?',
      message: "We'll email a link to $email where you can choose a new "
          'password.',
      confirmLabel: 'Send Link',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await AppScope.services(context).auth.sendPasswordReset(email);
      if (context.mounted) showSnack(context, 'Password reset email sent');
    } on AuthException catch (e) {
      if (context.mounted) showSnack(context, e.message);
    }
  }

  Future<void> _leaveHousehold(BuildContext context, Session session) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Leave ${session.household!.name}?',
      message: "You'll lose access to its chores and lists. You can rejoin "
          'if someone invites you again.',
      confirmLabel: 'Leave',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await AppScope.services(context).households.leaveHousehold(
            householdId: session.household!.id,
            profile: session.profile!,
          );
    } on Exception {
      if (context.mounted) showSnack(context, 'Could not leave. Try again.');
    }
  }

  Future<void> _logOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You can log back in any time with your email and password.',
      confirmLabel: 'Log Out',
    );
    if (confirmed && context.mounted) {
      final services = AppScope.services(context);
      final uid = AppScope.readSession(context).userId;
      // This phone stops getting the person's notifications.
      if (uid != null) await services.push.unregister(uid);
      // AuthGate shows the login screen once this finishes.
      await services.auth.logOut();
    }
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'HomeSync',
      applicationVersion: '0.1.0',
      applicationIcon: const Icon(Icons.home_rounded, size: 40),
      children: const [
        Text('A shared household organizer for chores, bills, shopping and '
            'reminders.\n\nCSEN 268 Group 7: Aidan Allen and Vaishnavi Patil.'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final profile = session.profile!;
    final household = session.household!;
    final living = session.members.where((m) => !m.isInvited).length;
    final invited = session.members.length - living;
    final notifications = profile.notifications;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // ---------- Invitations to other households ----------
        // Only real invitations from other people; old memberships only
        // matter when someone has no household (see the setup screen).
        for (final invite in session.invites)
          if (!invite.alreadyJoined)
            PendingInviteCard(
                key: ValueKey(invite.householdId), invite: invite),

        // ---------- Profile ----------
        Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: MemberAvatar(
              householdId: household.id,
              uid: profile.uid,
              radius: 26,
              fallback: Text(profile.initials),
            ),
            title: Text(profile.fullName),
            subtitle: Text(profile.email),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _open(context, const EditProfileScreen()),
          ),
        ),

        // ---------- Subscription ----------
        const _SectionHeader('Subscription'),
        ListTile(
          leading: Icon(Icons.workspace_premium,
              color: profile.isPremium
                  ? Theme.of(context).colorScheme.primary
                  : null),
          title: const Text('Subscription'),
          subtitle: Text(profile.isPremium
              ? 'Premium · from $premiumPriceLabel'
              : 'Free plan · Premium from $premiumPriceLabel'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, const SubscriptionScreen()),
        ),

        // ---------- Household ----------
        const _SectionHeader('Household'),
        ListTile(
          leading: const Icon(Icons.home_outlined),
          title: Text(household.name),
          subtitle: Text(household.address.isEmpty
              ? 'Add your address'
              : household.address.formatted),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, const HouseholdDetailsScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.groups_outlined),
          title: const Text('Members'),
          subtitle: Text(
              '$living ${living == 1 ? 'person lives' : 'people live'} here'
              '${invited == 0 ? '' : ' · $invited invited'}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, const MembersScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.person_add_alt_1_outlined),
          title: const Text('Invite someone'),
          subtitle: const Text('Add a roommate by name and email'),
          onTap: () => _invite(context),
        ),
        ListTile(
          leading: const Icon(Icons.add_home_outlined),
          title: const Text('Create a new household'),
          subtitle: const Text('Start over in a household of your own'),
          onTap: () => createHouseholdFlow(context),
        ),
        if (session.isOwner)
          ListTile(
            leading: Icon(Icons.delete_outline,
                color: Theme.of(context).colorScheme.error),
            title: Text('Delete household',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            subtitle: const Text('Removes it and all its data for everyone'),
            onTap: () => deleteHouseholdFlow(context),
          ),

        // ---------- Notifications ----------
        const _SectionHeader('Notifications'),
        SwitchListTile(
          secondary: const Icon(Icons.cleaning_services_outlined),
          title: const Text('Chore reminders'),
          subtitle: const Text('9 AM on due dates, and approval requests'),
          value: notifications.choreReminders,
          onChanged: (value) => _setReminders(context, profile,
              notifications.copyWith(choreReminders: value), value),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.receipt_long_outlined),
          title: const Text('Bill reminders'),
          subtitle:
              const Text('The day before, on the due date, and if overdue'),
          value: notifications.billReminders,
          onChanged: (value) => _setReminders(context, profile,
              notifications.copyWith(billReminders: value), value),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.shopping_bag_outlined),
          title: const Text('Shopping list updates'),
          subtitle: const Text('When someone adds or buys an item'),
          value: notifications.shoppingUpdates,
          onChanged: (value) => _updateProfile(
              context,
              profile.copyWith(
                  notifications:
                      notifications.copyWith(shoppingUpdates: value))),
        ),

        // ---------- Appearance ----------
        const _SectionHeader('Appearance'),
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: const Text('Theme'),
          subtitle: Text(switch (profile.themeMode) {
            ThemeMode.system => 'Same as phone',
            ThemeMode.light => 'Light',
            ThemeMode.dark => 'Dark',
          }),
          onTap: () => _chooseTheme(context, profile),
        ),

        // ---------- Account ----------
        const _SectionHeader('Account'),
        ListTile(
          leading: const Icon(Icons.lock_reset_outlined),
          title: const Text('Change password'),
          onTap: () => _changePassword(context, profile.email),
        ),
        if (!session.isOwner)
          ListTile(
            leading: const Icon(Icons.exit_to_app),
            title: const Text('Leave household'),
            onTap: () => _leaveHousehold(context, session),
          ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Log out'),
          onTap: () => _logOut(context),
        ),

        // ---------- About ----------
        const _SectionHeader('About'),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('About HomeSync'),
          subtitle: const Text('Version 0.1.0'),
          onTap: () => _showAbout(context),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall
            ?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }
}
