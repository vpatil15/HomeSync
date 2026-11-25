enum MemberStatus {
  /// Invited by email but has not joined yet.
  invited,

  /// Has an account and has joined the household.
  active,
}

enum MemberRole { owner, member }

/// Whether the invitation email reached the invited person. A Cloud Function
/// sends it and saves the result (see backend/functions).
enum InviteEmailStatus { sending, sent, failed }

/// A person in a household. Members are identified by their normalized email,
/// because that is how people are invited before they have an account.
class HouseholdMember {
  const HouseholdMember({
    required this.email,
    required this.name,
    required this.status,
    required this.role,
    this.uid,
    this.inviteEmail = InviteEmailStatus.sending,
  });

  final String email;
  final String name;
  final MemberStatus status;
  final MemberRole role;

  /// Set once the person has joined with their account.
  final String? uid;

  /// Only meaningful while the person is invited.
  final InviteEmailStatus inviteEmail;

  /// The id used in chores (collaborators and approver).
  String get id => email;

  bool get isInvited => status == MemberStatus.invited;
  bool get isOwner => role == MemberRole.owner;
}

/// An invitation the logged-in person can accept to join a household.
class PendingInvite {
  const PendingInvite({
    required this.householdId,
    required this.householdName,
    required this.invitedByName,
    this.alreadyJoined = false,
  });

  final String householdId;
  final String householdName;
  final String invitedByName;

  /// True when the person already joined this household but their profile
  /// is not linked to it (for example after switching away). They can go
  /// back in without a new invitation.
  final bool alreadyJoined;
}
