import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/snack.dart';
import '../models/household_member.dart';
import '../widgets/invite_actions.dart';
import '../widgets/invite_member_dialog.dart';

/// Everyone in the household, with options to invite, cancel invitations,
/// and (for the owner) remove members.
class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key});

  Future<void> _invite(BuildContext context) async {
    final email = await showInviteMemberDialog(context);
    if (email != null && context.mounted) showInvitedSnack(context, email);
  }

  Future<void> _resend(BuildContext context, HouseholdMember member) async {
    final householdId = AppScope.readSession(context).household!.id;
    final services = AppScope.services(context);
    if (services.inviteEmails.isConfigured) {
      final error = await emailInvite(services,
          householdId: householdId, memberId: member.id);
      if (context.mounted) {
        showSnack(context, error ?? 'Invite sent again to ${member.email}');
      }
      return;
    }
    // Without the email script, a Cloud Function (if deployed) sends it.
    try {
      await services.households
          .resendInvite(householdId: householdId, memberId: member.id);
      if (context.mounted) {
        showSnack(context, 'Invite sent again to ${member.email}');
      }
    } on Exception {
      if (context.mounted) showSnack(context, 'Could not resend. Try again.');
    }
  }

  Future<void> _remove(BuildContext context, HouseholdMember member) async {
    final session = AppScope.readSession(context);
    final households = AppScope.services(context).households;
    final confirmed = await showConfirmDialog(
      context,
      title: member.isInvited ? 'Cancel invitation?' : 'Remove ${member.name}?',
      message: member.isInvited
          ? '${member.name} will no longer be able to join.'
          : '${member.name} will lose access to this household.',
      confirmLabel: member.isInvited ? 'Cancel Invite' : 'Remove',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await households.removeMember(
        householdId: session.household!.id,
        memberId: member.id,
      );
    } on Exception {
      if (context.mounted) showSnack(context, 'Could not remove. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.session(context);
    final members = [...session.members]
      // Owner first, then people who joined, then invitations.
      ..sort((a, b) {
        int rank(HouseholdMember m) => m.isOwner ? 0 : (m.isInvited ? 2 : 1);
        return rank(a).compareTo(rank(b));
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Members')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          for (final member in members)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(member.name.isEmpty ? '?' : member.name[0]),
                ),
                title: Text(session.memberName(member.id)),
                subtitle: member.isInvited
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(member.email),
                          _InviteEmailLine(
                            member.inviteEmail,
                            emailsSetUp: AppScope.services(context)
                                .inviteEmails
                                .isConfigured,
                          ),
                        ],
                      )
                    : Text(member.email),
                isThreeLine: member.isInvited,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (member.isOwner) const _Tag('Owner'),
                    if (member.isInvited)
                      _InviteMenu(
                        onResend: () => _resend(context, member),
                        onShare: () => shareInvite(context, member.email),
                      ),
                    if (_canRemove(
                        session.isOwner, member, session.currentMemberId))
                      IconButton(
                        tooltip: member.isInvited ? 'Cancel invite' : 'Remove',
                        icon: const Icon(Icons.person_remove_outlined),
                        onPressed: () => _remove(context, member),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _invite(context),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Invite'),
      ),
    );
  }

  /// Anyone can cancel an invitation; only the owner removes people who
  /// joined. Matches the rules in backend/firestore.rules.
  static bool _canRemove(bool iAmOwner, HouseholdMember member, String myId) {
    if (member.id == myId || member.isOwner) return false;
    return member.isInvited || iAmOwner;
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Chip(
        label: Text(label),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// Resend the email, or share the invite another way.
class _InviteMenu extends StatelessWidget {
  const _InviteMenu({required this.onResend, required this.onShare});

  final VoidCallback onResend;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Invite options',
      icon: const Icon(Icons.forward_to_inbox_outlined),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: onResend,
          child: const ListTile(
            leading: Icon(Icons.email_outlined),
            title: Text('Resend invite email'),
          ),
        ),
        PopupMenuItem(
          value: onShare,
          child: const ListTile(
            leading: Icon(Icons.share_outlined),
            title: Text('Share invite'),
          ),
        ),
      ],
    );
  }
}

/// "Invite email sent", "Sending invite email..." or "Email could not be sent".
class _InviteEmailLine extends StatelessWidget {
  const _InviteEmailLine(this.status, {required this.emailsSetUp});

  final InviteEmailStatus status;

  /// When nothing sends emails yet, "sending" would never finish.
  final bool emailsSetUp;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, label, color) = switch (status) {
      InviteEmailStatus.sending when !emailsSetUp => (
          Icons.share_outlined,
          'Invited · use Share to send the invite',
          colors.onSurfaceVariant
        ),
      InviteEmailStatus.sending => (
          Icons.schedule_send_outlined,
          'Invited · sending email...',
          colors.onSurfaceVariant
        ),
      InviteEmailStatus.sent => (
          Icons.mark_email_read_outlined,
          'Invited · email sent',
          colors.primary
        ),
      InviteEmailStatus.failed => (
          Icons.error_outline,
          'Invited · email not sent, try resend',
          colors.error
        ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(label,
                style: TextStyle(color: color, fontSize: 12),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
