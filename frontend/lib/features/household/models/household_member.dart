enum MemberStatus {
  /// Invited by email but has not joined yet.
  invited,

  /// Has an account and has joined the household.
  active,
}

enum MemberRole { owner, member }

/// A person in a household. Members are identified by their normalized email,
/// because that is how people are invited before they have an account.
class HouseholdMember {
  const HouseholdMember({
    required this.email,
    required this.name,
    required this.status,
    required this.role,
    this.uid,
  });

  final String email;
  final String name;
  final MemberStatus status;
  final MemberRole role;

  /// Set once the person has joined with their account.
  final String? uid;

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
  });

  final String householdId;
  final String householdName;
  final String invitedByName;
}
