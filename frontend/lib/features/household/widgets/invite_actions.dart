import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/app_scope.dart';
import '../../../core/app_services.dart';
import '../../../shared/widgets/snack.dart';
import '../data/invite_email_service.dart';
import '../models/household_member.dart';

/// Emails the invitation and records whether it was sent, so the Members
/// screen can show it. Returns null when the email was sent, otherwise a
/// message explaining why not.
Future<String?> emailInvite(
  AppServices services, {
  required String householdId,
  required String memberId,
}) async {
  final emails = services.inviteEmails;
  if (!emails.isConfigured) {
    return 'Invite emails are not set up yet. Use Share to send the invite.';
  }
  try {
    await emails.send(householdId: householdId, memberId: memberId);
    await _saveStatus(services, householdId, memberId, InviteEmailStatus.sent);
    return null;
  } on Exception catch (e) {
    await _saveStatus(
        services, householdId, memberId, InviteEmailStatus.failed);
    return e is InviteEmailException
        ? e.message
        : 'The email could not be sent. Please try again.';
  }
}

Future<void> _saveStatus(AppServices services, String householdId,
    String memberId, InviteEmailStatus status) async {
  try {
    await services.households.setInviteEmailStatus(
        householdId: householdId, memberId: memberId, status: status);
  } on Exception {
    // Only the label on the Members screen depends on this.
  }
}

/// The invitation as a message people can send themselves, by text,
/// WhatsApp or their own email app.
String inviteMessage({
  required String inviterName,
  required String householdName,
  required String email,
}) {
  return '$inviterName invited you to join "$householdName" on HomeSync, '
      'the app for sharing chores, bills, shopping lists and messages with '
      'the people you live with.\n\n'
      'To join:\n'
      '1. Open the HomeSync app.\n'
      '2. Sign up, or log in, with this email address: $email\n'
      '3. Tap "Accept" on the invitation to $householdName.';
}

/// Opens the phone's share sheet with the invitation for [email].
Future<void> shareInvite(BuildContext context, String email) {
  final session = AppScope.readSession(context);
  // On iPads the share sheet needs to know where it was opened from.
  final box = context.findRenderObject() as RenderBox?;
  return _share(
    inviterName: session.profile!.fullName,
    householdName: session.household!.name,
    email: email,
    origin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  );
}

Future<void> _share({
  required String inviterName,
  required String householdName,
  required String email,
  Rect? origin,
}) {
  return SharePlus.instance.share(ShareParams(
    subject: 'Join $householdName on HomeSync',
    text: inviteMessage(
      inviterName: inviterName,
      householdName: householdName,
      email: email,
    ),
    sharePositionOrigin: origin,
  ));
}

/// Confirms a new invitation, with a Share button for sending it another way.
void showInvitedSnack(BuildContext context, String email) {
  final emailed = AppScope.services(context).inviteEmails.isConfigured;
  // Read now: the screen may be gone by the time Share is tapped.
  final session = AppScope.readSession(context);
  final inviterName = session.profile!.fullName;
  final householdName = session.household!.name;
  showSnack(
    context,
    emailed ? 'Invite sent to $email' : '$email is invited. Share the invite.',
    action: SnackBarAction(
      label: 'Share',
      onPressed: () => _share(
        inviterName: inviterName,
        householdName: householdName,
        email: email,
      ),
    ),
  );
}
